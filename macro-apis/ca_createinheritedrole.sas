/**********************************************************************************************/
/* Title :  ca_createInheritedRole                                                           */
/*                                                                                            */
/* Description :                                                                              */
/* This macro inherits a role into a context from the role of the same name assigned at its   */
/* immediate parent context. The parent role may be defined or inherited.                    */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context receiving the inherited role                */
/*      ca_role         : The name of the role to inherit                                     */
/*                                                                                            */
/* Output :                                                                                   */
/*      Message in the SAS log and the macro variables CA_ROLEID and CA_ROLE_STATUS.          */
/*      CA_ROLE_STATUS contains CREATED, EXISTS, INVALID, CONTEXTNOTFOUND,                   */
/*      PARENTROLENOTFOUND or ERROR.                                                          */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getRolesByContext                                                                         */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext             */
/*  createInheritedRoles                                                                      */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/createInheritedRoles          */
/*                                                                                            */
/* Version  :                                                                                 */
/* Since 2026.09                                                                              */
/*                                                                                            */
/*  YAML File            :                                                                    */
/*     https://developer.sas.com/api/apis/clinicalRepository-v3/specifications/openapi.yml    */
/*                                                                                            */
/* Copyright 2026, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.                   */
/* SPDX-License-Identifier: Apache-2.0                                                        */
/**********************************************************************************************/
%macro ca_createInheritedRole(
  ca_path=,
  ca_role=
  );

%local BASE_URI notes_option context_id item_id parent_context_id parent_role_id
       parent_path last_slash lookup_context_id lookup_phase role_start role_count
       found_role_id role_http_status inherited_value defined_context_id
       http_status message remediation details_count i;
%global ca_roleid ca_role_status ca_role_exists ca_role_inherited ca_role_definedcontextid;
%let ca_roleid=;
%let ca_role_status=;

%if %length(%sysfunc(strip(%superq(ca_role))))=0 %then %do;
%let ca_role_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_role is required.;
%return;
%end;

/* Find the immediate parent path. */
%let last_slash=%sysfunc(findc(%superq(ca_path),/,b));
%if &last_slash <= 1 %then %do;
%let ca_role_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: &ca_path has no parent context to inherit a role from.;
%return;
%end;
%let parent_path=%qsubstr(%superq(ca_path),1,%eval(&last_slash-1));

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* get target context id *************/
filename cirtitem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=cirtitem;
run;
%let context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname cirtitem json fileref=cirtitem;
data _null_;
    set cirtitem.alldata;
    if p1="id" then call symputx('context_id',value);
run;
libname cirtitem clear;
%end;
filename cirtitem clear;

%if "&context_id"="null" %then %do;
OPTIONS &notes_option;
%let ca_role_status=CONTEXTNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%return;
%end;

/* Check the target context and then its immediate parent for the named role. */
%let parent_context_id=null;
%let parent_role_id=;
%let lookup_phase=1;
%do %while(&lookup_phase <= 2);
%if &lookup_phase=1 %then %let lookup_context_id=&context_id;
%else %do;
filename cirpar temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(parent_path)))"
out=cirpar;
run;
%let parent_context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname cirpar json fileref=cirpar;
data _null_;
    set cirpar.alldata;
    if p1="id" then call symputx('parent_context_id',value);
run;
libname cirpar clear;
%end;
filename cirpar clear;
%let lookup_context_id=&parent_context_id;
%end;

%if "&lookup_context_id" ne "null" %then %do;
%let ca_role_exists=0;
%let ca_roleid=;
%let ca_role_inherited=;
%let ca_role_definedcontextid=;
%let role_start=0;
%let role_count=0;
%let found_role_id=;
%let inherited_value=;
%let defined_context_id=;
%let role_http_status=200;
%do %while(&role_start=0 or &role_start < &role_count);
filename cirroles temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles"
out=cirroles
query=("contextId"="&lookup_context_id" "start"="&role_start" "limit"="100");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%let role_http_status=&SYS_PROCHTTP_STATUS_CODE;
%if &role_http_status ne 200 %then %let role_start=&role_count;
%else %do;
libname cirroles json fileref=cirroles;
data _null_;
    set cirroles.root;
    call symputx('role_count',count,'l');
run;
%if %sysfunc(exist(cirroles.items)) %then %do;
data _null_;
    set cirroles.items;
    length role_inherited $20;
    if strip(name)=strip(symget('ca_role')) then do;
        role_inherited=upcase(strip(vvalue(inherited)));
        call symputx('found_role_id',id,'l');
        call symputx('inherited_value',(role_inherited in ('TRUE','1')),'l');
        call symputx('defined_context_id',definedContextId,'l');
    end;
run;
%end;
libname cirroles clear;
%if %length(%superq(found_role_id)) %then %let role_start=&role_count;
%else %let role_start=%eval(&role_start+100);
%end;
filename cirroles clear;
%end;
%if %length(%superq(found_role_id)) %then %do;
%let ca_role_exists=1;
%let ca_roleid=&found_role_id;
%let ca_role_inherited=&inherited_value;
%let ca_role_definedcontextid=&defined_context_id;
%if &lookup_phase=1 %then %do;
OPTIONS &notes_option;
%let ca_role_status=EXISTS;
%put NOTE: SAS Clinical Acceleration Macro: Role &ca_role already exists at &ca_path;
%return;
%end;
%let parent_role_id=&found_role_id;
%end;
%end;
%let lookup_phase=%eval(&lookup_phase+1);
%end;

%if %length(%superq(parent_role_id))=0 %then %do;
OPTIONS &notes_option;
%let ca_role_status=PARENTROLENOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Role &ca_role is not assigned at parent context &parent_path..;
%return;
%end;
%let ca_roleid=;

/********* create the inherited role *************/
filename cirbody temp;
data _null_;
    file cirbody;
    length body $200;
    body=cats('["',symget('parent_role_id'),'"]');
    put body;
run;

filename cirresp temp;
proc http method="POST" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles/inherited"
in=cirbody
out=cirresp
query=("contextId"="&context_id");
headers
    "Accept"="application/json, application/vnd.sas.collection"
    "Content-Type"="application/json"
    ;
run;
%let http_status=&SYS_PROCHTTP_STATUS_CODE;

libname cirresp json fileref=cirresp;
%let message=;
%let remediation=;
%let details_count=0;
%if &http_status=201 %then %do;
%if %sysfunc(exist(cirresp.items)) %then %do;
data _null_;
    set cirresp.items;
    call symputx('ca_roleid',id,'g');
run;
%end;
%end;
%else %do;
data _null_;
    set cirresp.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%end;
libname cirresp clear;
filename cirresp clear;
filename cirbody clear;

OPTIONS &notes_option;
%if &http_status=201 %then %do;
%let ca_role_status=CREATED;
%put NOTE: SAS Clinical Acceleration Macro: Inherited role &ca_role into &ca_path from &parent_path;
%end;
%else %do;
%let ca_role_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Role &ca_role was not inherited into &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;
