/**********************************************************************************************/
/* Title :  ca_addContextMember                                                              */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to add a user or group member to a repository context.                  */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context                                             */
/*      ca_member       : The user id or group name                                           */
/*      ca_member_type  : USER or GROUP (Default: USER)                                      */
/*      ca_member_path  : The context path containing a group member                         */
/*                                                                                            */
/* Output :                                                                                   */
/*      Macro variable CA_CONTEXTMEMBER_STATUS containing ADDED, EXISTS,                     */
/*      MEMBERNOTFOUND, CONTEXTNOTFOUND or ERROR.                                             */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getGroupsByContext                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext            */
/*  getMembership                                                                             */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getMembership                 */
/*  patchContextMembers                                                                       */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/patchContextMembers           */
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
%macro ca_addContextMember(
  ca_path=,
  ca_member=,
  ca_member_type=USER,
  ca_member_path=
  );

%local BASE_URI notes_option item_id member_id member_type http_status
       etag message remediation details_count i;
%global ca_contextmember_status;
%let ca_contextmember_status=;
%let member_type=%lowcase(&ca_member_type);

%if %length(%superq(ca_member_type))=0 %then %let member_type=user;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;

/* Base URI for the service call */
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* get context id *************/
filename acitem temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=acitem;
run;
%let item_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname acitem json fileref=acitem;
data _null_;
    set acitem.alldata;
    if p1="id" then call symputx('item_id',value);
run;
libname acitem clear;
%end;
filename acitem clear;

%if "&item_id"="null" %then %do;
OPTIONS &notes_option;
%let ca_contextmember_status=CONTEXTNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%return;
%end;

/********* resolve group member *************/
%let member_id=&ca_member;
%if "&member_type"="group" %then %do;
%global ca_group_exists ca_groupid;
%let ca_group_exists=0;
%let ca_groupid=;
filename acgrp temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_member_path)))"
out=acgrp;
run;
%let group_context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname acgrp json fileref=acgrp;
data _null_;
    set acgrp.alldata;
    if p1="id" then call symputx('group_context_id',value);
run;
libname acgrp clear;
%end;
filename acgrp clear;

%if "&group_context_id" ne "null" %then %do;
filename acgid temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=acgid
query=("contextId"="&group_context_id" "filter"="eq(name,'&ca_member')");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname acgid json fileref=acgid;
data _null_;
    set acgid.root;
    call symputx('ca_group_exists',count,'g');
run;
%if &ca_group_exists=1 %then %do;
data _null_;
    set acgid.items;
    call symputx('member_id',id,'l');
run;
%end;
libname acgid clear;
%end;
filename acgid clear;
%end;

%if &ca_group_exists ne 1 %then %do;
OPTIONS &notes_option;
%let ca_contextmember_status=MEMBERNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Member group &ca_member not found at &ca_member_path;
%return;
%end;
%end;

/********* get membership ETag *************/
filename achdr temp;
filename acget temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/memberships/&item_id"
out=acget
headerout=achdr;
headers "Accept"="application/json";
run;
%let etag=;
data _null_;
    infile achdr truncover;
    input line $char1000.;
    if upcase(strip(scan(line,1,':')))= "ETAG" then
        call symputx('etag',quote(strip(substr(line,index(line,':')+1)),"'"),'L');
run;
filename achdr clear;
filename acget clear;

/********* add the member *************/
filename acbody temp;
data _null_;
    file acbody;
    body=cats('{"version":1,"addMembers":[{"version":1,"id":"',
              symget('member_id'),'","typeId":"',symget('member_type'),'"}]}');
    put body;
run;

filename acresp temp;
proc http
method="PATCH"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/memberships/&item_id/members"
in=acbody
out=acresp
query=("action"="UPDATE_MEMBERS");
headers
    "Accept"="application/json"
    "Content-Type"="application/json"
    %if %length(%superq(etag)) %then %do; "If-Match"=&etag %end;
    ;
run;
%let http_status=&SYS_PROCHTTP_STATUS_CODE;

libname acresp json fileref=acresp;
%let message=;
%let remediation=;
%let details_count=0;
%if &http_status ne 200 and &http_status ne 204 and &http_status ne 409 %then %do;
data _null_;
    set acresp.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%end;
libname acresp clear;
filename acresp clear;
filename acbody clear;

OPTIONS &notes_option;
%if &http_status=200 or &http_status=204 %then %do;
%let ca_contextmember_status=ADDED;
%put NOTE: SAS Clinical Acceleration Macro: Added &member_type &ca_member to context &ca_path;
%end;
%else %if &http_status=409 %then %do;
%let ca_contextmember_status=EXISTS;
%put NOTE: SAS Clinical Acceleration Macro: &ca_member is already a member of context &ca_path;
%end;
%else %do;
%let ca_contextmember_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Member not added to context &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;