/**********************************************************************************************/
/* Title :  ca_isRoleMember                                                                   */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to check whether a user or group is a member of a role. The role can be */
/* assigned at the context or inherited by it. Role names are case-sensitive.                 */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context                                             */
/*      ca_role         : The name of the role                                                */
/*      ca_member       : The user id or group name                                           */
/*      ca_member_type  : USER or GROUP (Default: USER)                                       */
/*      ca_member_path  : The context path where the group is defined                         */
/*                        (Default: ca_path)                                                  */
/*                                                                                            */
/* Output :                                                                                   */
/*      Macro variable CA_ISROLEMEMBER containing 1 if the user or group is a member of the   */
/*      role and 0 if not, or if the context, role or group cannot be found.                  */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getGroupsByContext                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext            */
/*  getRolesByContext                                                                         */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext             */
/*  getRoleMembers                                                                            */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRoleMembers                */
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
%macro ca_isRoleMember(
  ca_path=,
  ca_role=,
  ca_member=,
  ca_member_type=USER,
  ca_member_path=
  );

%local BASE_URI notes_option member_type member_id member_path context_id
       member_context_id group_count role_id role_start role_count role_more
       page_start page_count page_more page_status hasid dsid rc found
       message remediation details_count i;
%global ca_isrolemember;
%let ca_isrolemember=0;
%let member_type=%lowcase(&ca_member_type);
%let member_id=&ca_member;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* resolve a group member id *************/
%if "&member_type"="group" %then %do;
%let member_path=&ca_member_path;
%if %length(%superq(ca_member_path))=0 %then %let member_path=&ca_path;
filename iritem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(member_path)))"
out=iritem;
run;
%let member_context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname iritem json fileref=iritem;
data _null_;
    set iritem.alldata;
    if p1="id" then call symputx('member_context_id',value);
run;
libname iritem clear;
%end;
filename iritem clear;

%let group_count=0;
%if "&member_context_id" ne "null" %then %do;
filename irgrp temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=irgrp
query=("contextId"="&member_context_id" "filter"="eq(name,'&ca_member')");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname irgrp json fileref=irgrp;
data _null_;
    set irgrp.root;
    call symputx('group_count',count,'l');
run;
%if &group_count=1 %then %do;
data _null_;
    set irgrp.items;
    call symputx('member_id',id,'l');
run;
%end;
libname irgrp clear;
%end;
filename irgrp clear;
%end;

%if &group_count ne 1 %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Group &ca_member not found at &member_path;
%return;
%end;
%end;

/********* get context id *************/
filename irctx temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=irctx;
run;
%let context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname irctx json fileref=irctx;
data _null_;
    set irctx.alldata;
    if p1="id" then call symputx('context_id',value);
run;
libname irctx clear;
%end;
filename irctx clear;

%if "&context_id"="null" %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%return;
%end;

/********* get role id *************/
%let role_id=;
%let role_start=0;
%let role_count=0;
%let role_more=1;
%let page_status=200;
%let message=;
%let remediation=;
%let details_count=0;
%do %while(&role_more=1);
filename irrole temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles"
out=irrole
query=("contextId"="&context_id" "start"="&role_start" "limit"="100");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%let page_status=&SYS_PROCHTTP_STATUS_CODE;
libname irrole json fileref=irrole;
%if &page_status=200 %then %do;
data _null_;
    set irrole.root;
    call symputx('role_count',count,'l');
run;
%if %sysfunc(exist(irrole.items)) %then %do;
data _null_;
    set irrole.items;
    if strip(name)=strip(symget('ca_role')) then
        call symputx('role_id',id,'l');
run;
%end;
%let role_start=%eval(&role_start+100);
%if %length(%superq(role_id)) %then %let role_more=0;
%else %let role_more=%eval(&role_start < &role_count);
%end;
%else %do;
data _null_;
    set irrole.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%let role_more=0;
%end;
libname irrole clear;
filename irrole clear;
%end;

%if &page_status ne 200 %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Cannot get role id for &ca_role in &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%return;
%end;
%if %length(%superq(role_id))=0 %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Role &ca_role not found at &ca_path;
%return;
%end;

/********* page through the role members *************/
%let found=0;
%let page_start=0;
%let page_count=0;
%let page_more=1;
%let page_status=200;
%do %while(&page_more=1);
filename irmem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/roles/&role_id/members"
out=irmem
query=("start"="&page_start" "limit"="100");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%let page_status=&SYS_PROCHTTP_STATUS_CODE;
libname irmem json fileref=irmem;
%if &page_status ne 200 %then %do;
data _null_;
    set irmem.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%let page_more=0;
%end;
%else %do;
data _null_;
    set irmem.root;
    call symputx('page_count',count,'l');
run;
/* an empty collection has an items table without the id column */
%let hasid=0;
%if %sysfunc(exist(irmem.items)) %then %do;
%let dsid=%sysfunc(open(irmem.items));
%if &dsid > 0 %then %do;
%if %sysfunc(varnum(&dsid,id)) > 0 %then %let hasid=1;
%let rc=%sysfunc(close(&dsid));
%end;
%end;
%if &hasid=1 %then %do;
data _null_;
    set irmem.items;
    if id=symget('member_id') and typeId=symget('member_type') then
        call symputx('found',1,'l');
run;
%end;
%let page_start=%eval(&page_start+100);
%if &found=1 %then %let page_more=0;
%else %let page_more=%eval(&page_start < &page_count);
%end;
libname irmem clear;
filename irmem clear;
%end;

OPTIONS &notes_option;
%if &page_status ne 200 %then %do;
%put ERROR: SAS Clinical Acceleration Macro: Cannot get the members of role &ca_role at &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%else %let ca_isrolemember=&found;
%mend;
