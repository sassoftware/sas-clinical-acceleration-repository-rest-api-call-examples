/**********************************************************************************************/
/* Title :  ca_addRolePrivilege                                                               */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to add a privilege to a role at a specified context. The role can be    */
/* assigned at the context or inherited by it.                                                */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context                                             */
/*      ca_role         : The name of the role                                                */
/*      ca_privilege    : The id of the privilege, for example PRIVILEGE_SIGN_FILE            */
/*                                                                                            */
/* Output :                                                                                   */
/*      Message in the SAS log and the macro variable CA_ROLEPRIVILEGE_STATUS.                */
/*      CA_ROLEPRIVILEGE_STATUS contains ADDED, EXISTS, INVALID, ROLENOTFOUND or ERROR.       */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getRolesByContext                                                                         */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext             */
/*  getRole                                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRole                       */
/*  patchRolePrivileges                                                                       */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/patchRolePrivileges           */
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
%macro ca_addRolePrivilege(
  ca_path=,
  ca_role=,
  ca_privilege=
  );

%local BASE_URI notes_option context_id role_id role_http_status
       role_start role_count etag priv_http_status message remediation details_count i;
%global ca_roleprivilege_status;
%let ca_roleprivilege_status=;

%if %length(%superq(ca_privilege))=0 %then %do;
%let ca_roleprivilege_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_privilege is required.;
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
%let ca_roleprivilege_status=ROLENOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%return;
%end;

/********* get role id *************/
%let role_start=0;
%let role_count=0;
%let role_id=;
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
        call symputx('role_id',id,'l');
run;
%end;
libname crroles clear;
%if %length(%superq(role_id)) %then %let role_start=&role_count;
%else %let role_start=%eval(&role_start+100);
%end;
filename crroles clear;
%end;

%if &role_http_status ne 200 or %length(%superq(role_id))=0 %then %do;
OPTIONS &notes_option;
%let ca_roleprivilege_status=ROLENOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Role &ca_role not found at &ca_path;
%return;
%end;

/********* get the current ETag of the role *************/
filename crhdr temp;
filename crget temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles/&role_id"
out=crget
headerout=crhdr;
headers "Accept"="application/json";
run;
%let etag=;
data _null_;
    infile crhdr truncover;
    input line $char1000.;
    if upcase(strip(scan(line,1,':')))='ETAG' then
        call symputx('etag',quote(strip(substr(line,index(line,':')+1)),"'"),'L');
run;
filename crhdr clear;
filename crget clear;

/********* add the privilege *************/
filename crbody temp;
data _null_;
    file crbody;
    length body $1000;
    body=cats('{"version":1,"addPrivileges":["',symget('ca_privilege'),'"]}');
    put body;
run;

filename crresp temp;
proc http method="PATCH" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles/&role_id/privileges"
in=crbody
out=crresp
query=("action"="UPDATE_PRIVILEGES");
headers
    "Accept"="application/json"
    "Content-Type"="application/json"
    %if %length(&etag) %then %do;
    "If-Match"=&etag
    %end;
    ;
run;
%let priv_http_status=&SYS_PROCHTTP_STATUS_CODE;

libname crresp json fileref=crresp;
%let message=;
%let remediation=;
%let details_count=0;
%if &priv_http_status ne 200 and &priv_http_status ne 409 %then %do;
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
filename crbody clear;

OPTIONS &notes_option;
%if &priv_http_status=200 %then %do;
%let ca_roleprivilege_status=ADDED;
%put NOTE: SAS Clinical Acceleration Macro: Privilege &ca_privilege was added to role &ca_role at &ca_path;
%end;
%else %if &priv_http_status=409 %then %do;
%let ca_roleprivilege_status=EXISTS;
%put NOTE: SAS Clinical Acceleration Macro: Role &ca_role already has &ca_privilege;
%end;
%else %do;
%let ca_roleprivilege_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Privilege not added: &ca_privilege to role &ca_role at &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;
