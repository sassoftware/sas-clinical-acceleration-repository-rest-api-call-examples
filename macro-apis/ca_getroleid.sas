/**********************************************************************************************/
/* Title :  ca_getRoleId                                                                      */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to get the id of a named role at a specified context. The role can be   */
/* assigned at the context or inherited by it. Role names are case-sensitive.                 */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context                                             */
/*      ca_role         : The name of the role                                                */
/*                                                                                            */
/* Output :                                                                                   */
/*      Macro variable CA_ROLEID containing the role id.                                      */
/*      Macro variable CA_ROLE_EXISTS containing 1 if found and 0 if not found.              */
/*      Macro variable CA_ROLE_INHERITED containing 1 if the role is inherited and 0 if it is */
/*      assigned at the context.                                                              */
/*      Macro variable CA_ROLE_DEFINEDCONTEXTID containing the id of the context where the    */
/*      role is defined.                                                                      */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getRolesByContext                                                                         */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext             */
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
%macro ca_getRoleId(
  ca_path=,
  ca_role=
  );

%local BASE_URI notes_option context_id role_http_status role_start role_count
       role_more message remediation details_count i;
%global ca_role_exists ca_roleid ca_role_inherited ca_role_definedcontextid;
%let ca_role_exists=0;
%let ca_roleid=;
%let ca_role_inherited=;
%let ca_role_definedcontextid=;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;

/* Base URI for the service call */
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* get context id *************/
filename cgitem temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=cgitem;
run;
%let context_id=null;
%let message=;
%let remediation=;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname cgitem json fileref=cgitem;
data _null_;
    set cgitem.alldata;
    if p1="id" then call symputx('context_id',value);
run;
libname cgitem clear;
%end;
%else %do;
libname cgitem json fileref=cgitem;
data _null_;
    set cgitem.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
run;
libname cgitem clear;
%end;
filename cgitem clear;

%if "&context_id"="null" %then %do;
OPTIONS &notes_option;
%put NOTE: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%return;
%end;

/********* get role id *************/
%let role_start=0;
%let role_count=0;
%let role_more=1;
%let role_http_status=200;
%let details_count=0;
%do %while(&role_more=1);
filename cgrole temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles"
out=cgrole
query=("contextId"="&context_id" "start"="&role_start" "limit"="100");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%let role_http_status=&SYS_PROCHTTP_STATUS_CODE;

libname cgrole json fileref=cgrole;
%if &role_http_status=200 %then %do;
data _null_;
    set cgrole.root;
    call symputx('role_count',count,'l');
run;
%if %sysfunc(exist(cgrole.items)) %then %do;
data _null_;
    set cgrole.items;
    length inh $20;
    if strip(name)=strip(symget('ca_role')) then do;
        inh=upcase(strip(vvalue(inherited)));
        call symputx('ca_role_exists',1,'g');
        call symputx('ca_roleid',id,'g');
        call symputx('ca_role_inherited',(inh in ('TRUE','1')),'g');
        call symputx('ca_role_definedcontextid',definedContextId,'g');
    end;
run;
%end;
%let role_start=%eval(&role_start+100);
%if &ca_role_exists=1 %then %let role_more=0;
%else %let role_more=%eval(&role_start < &role_count);
%end;
%else %do;
data _null_;
    set cgrole.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%let role_more=0;
%end;
libname cgrole clear;
filename cgrole clear;
%end;

OPTIONS &notes_option;
%if &role_http_status ne 200 %then %do;
%put ERROR: SAS Clinical Acceleration Macro: Cannot get role id for &ca_role in &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;
