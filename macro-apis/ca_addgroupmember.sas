/**********************************************************************************************/
/* Title :  ca_addGroupMember                                                                */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to add a user or group member to a Clinical Repository group.           */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context containing the target group                */
/*      ca_group        : The name of the target group                                       */
/*      ca_member       : The user id or group name                                           */
/*      ca_member_type  : USER or GROUP (Default: USER)                                      */
/*      ca_member_path  : The context path containing a group member                         */
/*                                                                                            */
/* Output :                                                                                   */
/*      Macro variable CA_GROUPMEMBER_STATUS containing ADDED, EXISTS, GROUPNOTFOUND,         */
/*      MEMBERNOTFOUND or ERROR.                                                              */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getGroupsByContext                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext            */
/*  getGroup                                                                                  */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroup                     */
/*  patchGroupMembers                                                                         */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/patchGroupMembers            */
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
%macro ca_addGroupMember(
  ca_path=,
  ca_group=,
  ca_member=,
  ca_member_type=USER,
  ca_member_path=
  );

%local BASE_URI notes_option context_id group_id member_id member_type
       http_status etag message remediation details_count i;
%global ca_groupmember_status;
%let ca_groupmember_status=;
%let member_type=%lowcase(&ca_member_type);
%if %length(%superq(ca_member_type))=0 %then %let member_type=user;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* get target context id *************/
filename agitem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=agitem;
run;
%let context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname agitem json fileref=agitem;
data _null_;
    set agitem.alldata;
    if p1="id" then call symputx('context_id',value);
run;
libname agitem clear;
%end;
filename agitem clear;

/********* get target group id *************/
%let group_id=null;
%if "&context_id" ne "null" %then %do;
filename aggrp temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=aggrp
query=("contextId"="&context_id" "filter"="eq(name,'&ca_group')");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname aggrp json fileref=aggrp;
data _null_;
    set aggrp.root;
    call symputx('group_count',count,'l');
run;
%if &group_count=1 %then %do;
data _null_;
    set aggrp.items;
    call symputx('group_id',id,'l');
run;
%end;
libname aggrp clear;
%end;
filename aggrp clear;
%end;

%if "&group_id"="null" %then %do;
OPTIONS &notes_option;
%let ca_groupmember_status=GROUPNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Group &ca_group not found at &ca_path;
%return;
%end;

/********* resolve group member *************/
%let member_id=&ca_member;
%if "&member_type"="group" %then %do;
filename agctx temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_member_path)))"
out=agctx;
run;
%let member_context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname agctx json fileref=agctx;
data _null_;
    set agctx.alldata;
    if p1="id" then call symputx('member_context_id',value);
run;
libname agctx clear;
%end;
filename agctx clear;

%let member_id=null;
%if "&member_context_id" ne "null" %then %do;
filename agmid temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=agmid
query=("contextId"="&member_context_id" "filter"="eq(name,'&ca_member')");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname agmid json fileref=agmid;
data _null_;
    set agmid.root;
    call symputx('member_count',count,'l');
run;
%if &member_count=1 %then %do;
data _null_;
    set agmid.items;
    call symputx('member_id',id,'l');
run;
%end;
libname agmid clear;
%end;
filename agmid clear;
%end;

%if "&member_id"="null" %then %do;
OPTIONS &notes_option;
%let ca_groupmember_status=MEMBERNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Member group &ca_member not found at &ca_member_path;
%return;
%end;
%end;

/********* get group ETag *************/
filename aghdr temp;
filename agget temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups/&group_id"
out=agget
headerout=aghdr;
headers "Accept"="application/json, application/vnd.sas.clinical.group";
run;
%let etag=;
data _null_;
    infile aghdr truncover;
    input line $char1000.;
    if upcase(strip(scan(line,1,':')))= "ETAG" then
        call symputx('etag',quote(strip(substr(line,index(line,':')+1)),"'"),'L');
run;
filename aghdr clear;
filename agget clear;

/********* add the member *************/
filename agbody temp;
data _null_;
    file agbody;
    body=cats('{"version":1,"addMembers":[{"version":1,"id":"',
              symget('member_id'),'","typeId":"',symget('member_type'),'"}]}');
    put body;
run;

filename agresp temp;
proc http method="PATCH" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups/&group_id/members"
in=agbody
out=agresp
query=("action"="UPDATE_MEMBERS");
headers
    "Accept"="application/json, application/vnd.sas.clinical.group"
    "Content-Type"="application/json"
    %if %length(%superq(etag)) %then %do; "If-Match"=&etag %end;
    ;
run;
%let http_status=&SYS_PROCHTTP_STATUS_CODE;

libname agresp json fileref=agresp;
%let message=;
%let remediation=;
%let details_count=0;
%if &http_status ne 200 and &http_status ne 409 %then %do;
data _null_;
    set agresp.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%end;
libname agresp clear;
filename agresp clear;
filename agbody clear;

OPTIONS &notes_option;
%if &http_status=200 %then %do;
%let ca_groupmember_status=ADDED;
%put NOTE: SAS Clinical Acceleration Macro: Added &member_type &ca_member to &ca_group at &ca_path;
%end;
%else %if &http_status=409 %then %do;
%let ca_groupmember_status=EXISTS;
%put NOTE: SAS Clinical Acceleration Macro: &ca_member is already a member of &ca_group at &ca_path;
%end;
%else %do;
%let ca_groupmember_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Member not added to &ca_group at &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;