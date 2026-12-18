/**********************************************************************************************/
/* Title :  ca_addRoleMember                                                                  */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to add a user or group to a role at a specified context. The role can   */
/* be assigned at the context or inherited by it.                                             */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context                                             */
/*      ca_role         : The name of the role                                                */
/*      ca_member       : The user id or group name                                           */
/*      ca_member_type  : USER or GROUP (Default: USER)                                      */
/*      ca_member_path  : The context path containing a group member                         */
/*                        (Default: the value of ca_path)                                     */
/*                                                                                            */
/* Output :                                                                                   */
/*      Message in the SAS log and the macro variable CA_ROLEMEMBER_STATUS.                   */
/*      CA_ROLEMEMBER_STATUS contains ADDED, EXISTS, INVALID, ROLENOTFOUND, MEMBERNOTFOUND    */
/*      or ERROR.                                                                             */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getRolesByContext                                                                         */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext             */
/*  getGroupsByContext                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext            */
/*  getRole                                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRole                       */
/*  patchRoleMembers                                                                          */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/patchRoleMembers              */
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
%macro ca_addRoleMember(
  ca_path=,
  ca_role=,
  ca_member=,
  ca_member_type=USER,
  ca_member_path=
  );

%local BASE_URI notes_option context_id role_id role_http_status role_start role_count
       member_type member_id member_path member_context_id member_count etag
       http_status message remediation details_count i;
%global ca_rolemember_status;
%let ca_rolemember_status=;
%let member_type=%lowcase(&ca_member_type);
%let member_id=&ca_member;

%if %length(%superq(ca_member))=0 %then %do;
%let ca_rolemember_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_member is required.;
%return;
%end;
%if "&member_type" ne "user" and "&member_type" ne "group" %then %do;
%let ca_rolemember_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_member_type must be USER or GROUP.;
%return;
%end;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* get context id *************/
filename aritem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=aritem;
run;
%let context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname aritem json fileref=aritem;
data _null_;
    set aritem.alldata;
    if p1="id" then call symputx('context_id',value);
run;
libname aritem clear;
%end;
filename aritem clear;

%if "&context_id"="null" %then %do;
OPTIONS &notes_option;
%let ca_rolemember_status=ROLENOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%return;
%end;

/********* get role id *************/
%let role_start=0;
%let role_count=0;
%let role_id=;
%let role_http_status=200;
%do %while(&role_start=0 or &role_start < &role_count);
filename arroles temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles"
out=arroles
query=("contextId"="&context_id" "start"="&role_start" "limit"="100");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%let role_http_status=&SYS_PROCHTTP_STATUS_CODE;
%if &role_http_status ne 200 %then %let role_start=&role_count;
%else %do;
libname arroles json fileref=arroles;
data _null_;
    set arroles.root;
    call symputx('role_count',count,'l');
run;
%if %sysfunc(exist(arroles.items)) %then %do;
data _null_;
    set arroles.items;
    if strip(name)=strip(symget('ca_role')) then
        call symputx('role_id',id,'l');
run;
%end;
libname arroles clear;
%if %length(%superq(role_id)) %then %let role_start=&role_count;
%else %let role_start=%eval(&role_start+100);
%end;
filename arroles clear;
%end;

%if &role_http_status ne 200 or %length(%superq(role_id))=0 %then %do;
OPTIONS &notes_option;
%let ca_rolemember_status=ROLENOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Role &ca_role not found at &ca_path;
%return;
%end;

/********* a group is added by its id *************/
%if "&member_type"="group" %then %do;
%let member_path=&ca_member_path;
%if %length(%superq(ca_member_path))=0 %then %let member_path=&ca_path;

filename arctx temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(member_path)))"
out=arctx;
run;
%let member_context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname arctx json fileref=arctx;
data _null_;
    set arctx.alldata;
    if p1="id" then call symputx('member_context_id',value);
run;
libname arctx clear;
%end;
filename arctx clear;

%let member_id=null;
%if "&member_context_id" ne "null" %then %do;
filename armid temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=armid
query=("contextId"="&member_context_id" "filter"="eq(name,'&ca_member')");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname armid json fileref=armid;
data _null_;
    set armid.root;
    call symputx('member_count',count,'l');
run;
%if &member_count=1 %then %do;
data _null_;
    set armid.items;
    call symputx('member_id',id,'l');
run;
%end;
libname armid clear;
%end;
filename armid clear;
%end;

%if "&member_id"="null" %then %do;
OPTIONS &notes_option;
%let ca_rolemember_status=MEMBERNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Group &ca_member not found at &member_path;
%return;
%end;
%end;

/********* get the current ETag of the role *************/
filename arhdr temp;
filename arget temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles/&role_id"
out=arget
headerout=arhdr;
headers "Accept"="application/json";
run;
%let etag=;
data _null_;
    infile arhdr truncover;
    input line $char1000.;
    if upcase(strip(scan(line,1,':')))='ETAG' then
        call symputx('etag',quote(strip(substr(line,index(line,':')+1)),"'"),'L');
run;
filename arhdr clear;
filename arget clear;

/********* add the member *************/
filename arbody temp;
data _null_;
    file arbody;
    length body $1000;
    body=cats('{"version":1,"addMembers":[{"version":1,"id":"',symget('member_id'),
              '","typeId":"',symget('member_type'),'"}]}');
    put body;
run;

filename arresp temp;
proc http method="PATCH" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles/&role_id/members"
in=arbody
out=arresp
query=("action"="UPDATE_MEMBERS");
headers
    "Accept"="application/json"
    "Content-Type"="application/json"
    %if %length(&etag) %then %do;
    "If-Match"=&etag
    %end;
    ;
run;
%let http_status=&SYS_PROCHTTP_STATUS_CODE;

libname arresp json fileref=arresp;
%let message=;
%let remediation=;
%let details_count=0;
%if &http_status ne 200 and &http_status ne 409 %then %do;
data _null_;
    set arresp.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%end;
libname arresp clear;
filename arresp clear;
filename arbody clear;

OPTIONS &notes_option;
%if &http_status=200 %then %do;
%let ca_rolemember_status=ADDED;
%put NOTE: SAS Clinical Acceleration Macro: Added &ca_member to role &ca_role at &ca_path;
%end;
%else %if &http_status=409 %then %do;
%let ca_rolemember_status=EXISTS;
%put NOTE: SAS Clinical Acceleration Macro: &ca_member is already a member of role &ca_role;
%end;
%else %do;
%let ca_rolemember_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Member not added to role &ca_role at &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;
