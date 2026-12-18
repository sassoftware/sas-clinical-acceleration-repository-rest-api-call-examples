/**********************************************************************************************/
/* Title :  ca_createRole                                                                     */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to create a role at a specified context. An existing role, including an */
/* inherited role, is left unchanged.                                                         */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context                                             */
/*      ca_role         : The name of the role                                                */
/*                                                                                            */
/* Output :                                                                                   */
/*      Message in the SAS log and the macro variables CA_ROLEID and CA_ROLE_STATUS.          */
/*      CA_ROLE_STATUS contains CREATED, EXISTS, INVALID, CONTEXTNOTFOUND or ERROR.           */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getRolesByContext                                                                         */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext             */
/*  createRole                                                                                */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/createRole                    */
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
%macro ca_createRole(
  ca_path=,
  ca_role=
  );

%local BASE_URI notes_option context_id item_id role_http_status
       role_start role_count found_role_id message remediation details_count i;
%global ca_roleid ca_role_status;
%let ca_roleid=;
%let ca_role_status=;

%if %length(%superq(ca_role))=0 %then %do;
%let ca_role_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_role is required.;
%return;
%end;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* get context id *************/
filename critem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=critem;
run;
%let context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname critem json fileref=critem;
data _null_;
    set critem.alldata;
    if p1="id" then call symputx('context_id',value);
run;
libname critem clear;
%end;
filename critem clear;

%if "&context_id"="null" %then %do;
OPTIONS &notes_option;
%let ca_role_status=CONTEXTNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%return;
%end;

/********* do not recreate an existing assigned or inherited role *************/
%let role_start=0;
%let role_count=0;
%let found_role_id=;
%let role_http_status=200;
%do %while(&role_start=0 or &role_start < &role_count);
filename crroles temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles"
out=crroles
query=("contextId"="&context_id" "start"="&role_start" "limit"="100");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%let role_http_status=&SYS_PROCHTTP_STATUS_CODE;
%if &role_http_status ne 200 %then %let role_start=&role_count;
%else %do;
libname crroles json fileref=crroles;
data _null_;
    set crroles.root;
    call symputx('role_count',count,'l');
run;
%if %sysfunc(exist(crroles.items)) %then %do;
data _null_;
    set crroles.items;
    if strip(name)=strip(symget('ca_role')) then
        call symputx('found_role_id',id,'l');
run;
%end;
libname crroles clear;
%if %length(%superq(found_role_id)) %then %let role_start=&role_count;
%else %let role_start=%eval(&role_start+100);
%end;
filename crroles clear;
%end;

%if &role_http_status ne 200 %then %do;
OPTIONS &notes_option;
%let ca_role_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Cannot check for existing role &ca_role at &ca_path;
%return;
%end;

%if %length(%superq(found_role_id)) %then %do;
OPTIONS &notes_option;
%let ca_roleid=&found_role_id;
%let ca_role_status=EXISTS;
%put NOTE: SAS Clinical Acceleration Macro: Role &ca_role already exists at &ca_path;
%return;
%end;

/********* create the role *************/
filename crresp temp;
proc http method="POST" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles"
out=crresp
query=("contextId"="&context_id" "name"="&ca_role");
headers
    "Accept"="application/json, application/vnd.sas.clinical.role+json"
    "Content-Type"="application/json"
    ;
run;
%let role_http_status=&SYS_PROCHTTP_STATUS_CODE;

libname crresp json fileref=crresp;
%let message=;
%let remediation=;
%let details_count=0;
%if &role_http_status=201 %then %do;
data _null_;
    set crresp.root;
    call symputx('ca_roleid',id,'g');
run;
%end;
%else %if &role_http_status ne 409 %then %do;
data _null_;
    set crresp.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%end;
libname crresp clear;
filename crresp clear;

OPTIONS &notes_option;
%if &role_http_status=201 %then %do;
%let ca_role_status=CREATED;
%put NOTE: SAS Clinical Acceleration Macro: Role was created: &ca_role at &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: Role id: &ca_roleid;
%end;
%else %if &role_http_status=409 %then %do;
%let ca_role_status=EXISTS;
%put NOTE: SAS Clinical Acceleration Macro: Role &ca_role already exists at &ca_path;
%end;
%else %do;
%let ca_role_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Role not created: &ca_role at &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;