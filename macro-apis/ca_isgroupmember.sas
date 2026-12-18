/**********************************************************************************************/
/* Title :  ca_isGroupMember                                                                  */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to check whether a user or group is a member of a group.                */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context containing the target group                 */
/*      ca_group        : The name of the target group                                        */
/*      ca_member       : The user id or group name                                           */
/*      ca_member_type  : USER or GROUP (Default: USER)                                       */
/*      ca_member_path  : The context path where a group member is defined                    */
/*                                                                                            */
/* Output :                                                                                   */
/*      Macro variable CA_ISGROUPMEMBER containing 1 if the user or group is a member of the  */
/*      group and 0 if not, or if the context or a group cannot be found.                     */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getGroupsByContext                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext            */
/*  getAssignedGroupMembers                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getAssignedGroupMembers       */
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
%macro ca_isGroupMember(
  ca_path=,
  ca_group=,
  ca_member=,
  ca_member_type=USER,
  ca_member_path=
  );

%local BASE_URI notes_option member_type member_id context_id member_context_id
       group_id group_count page_start page_count page_more page_status hasid dsid rc
       found message remediation details_count i;
%global ca_isgroupmember;
%let ca_isgroupmember=0;
%let member_type=%lowcase(&ca_member_type);
%let member_id=&ca_member;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* resolve a group member id *************/
%if "&member_type"="group" %then %do;
filename igitem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_member_path)))"
out=igitem;
run;
%let member_context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname igitem json fileref=igitem;
data _null_;
    set igitem.alldata;
    if p1="id" then call symputx('member_context_id',value);
run;
libname igitem clear;
%end;
filename igitem clear;

%let group_count=0;
%if "&member_context_id" ne "null" %then %do;
filename igmgrp temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=igmgrp
query=("contextId"="&member_context_id" "filter"="eq(name,'&ca_member')");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname igmgrp json fileref=igmgrp;
data _null_;
    set igmgrp.root;
    call symputx('group_count',count,'l');
run;
%if &group_count=1 %then %do;
data _null_;
    set igmgrp.items;
    call symputx('member_id',id,'l');
run;
%end;
libname igmgrp clear;
%end;
filename igmgrp clear;
%end;

%if &group_count ne 1 %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Group &ca_member not found at &ca_member_path;
%return;
%end;
%end;

/********* get target context id *************/
filename igctx temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=igctx;
run;
%let context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname igctx json fileref=igctx;
data _null_;
    set igctx.alldata;
    if p1="id" then call symputx('context_id',value);
run;
libname igctx clear;
%end;
filename igctx clear;

%if "&context_id"="null" %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%return;
%end;

/********* get target group id *************/
%let group_id=;
%let group_count=0;
filename iggrp temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=iggrp
query=("contextId"="&context_id" "filter"="eq(name,'&ca_group')");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname iggrp json fileref=iggrp;
data _null_;
    set iggrp.root;
    call symputx('group_count',count,'l');
run;
%if &group_count=1 %then %do;
data _null_;
    set iggrp.items;
    call symputx('group_id',id,'l');
run;
%end;
libname iggrp clear;
%end;
filename iggrp clear;

%if &group_count ne 1 %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Group &ca_group not found at &ca_path;
%return;
%end;

/********* page through the group members *************/
%let found=0;
%let page_start=0;
%let page_count=0;
%let page_more=1;
%let page_status=200;
%let message=;
%let remediation=;
%let details_count=0;
%do %while(&page_more=1);
filename igmem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups/&group_id/members"
out=igmem
query=("start"="&page_start" "limit"="100");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%let page_status=&SYS_PROCHTTP_STATUS_CODE;
libname igmem json fileref=igmem;
%if &page_status ne 200 %then %do;
data _null_;
    set igmem.alldata;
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
    set igmem.root;
    call symputx('page_count',count,'l');
run;
/* an empty group gives an items table with only ordinal columns */
%let hasid=0;
%if %sysfunc(exist(igmem.items)) %then %do;
%let dsid=%sysfunc(open(igmem.items));
%if &dsid > 0 %then %do;
%if %sysfunc(varnum(&dsid,id)) > 0 %then %let hasid=1;
%let rc=%sysfunc(close(&dsid));
%end;
%end;
%if &hasid=1 %then %do;
data _null_;
    set igmem.items;
    if id=symget('member_id') and typeId=symget('member_type') then
        call symputx('found',1,'l');
run;
%end;
%let page_start=%eval(&page_start+100);
%if &found=1 %then %let page_more=0;
%else %let page_more=%eval(&page_start < &page_count);
%end;
libname igmem clear;
filename igmem clear;
%end;

OPTIONS &notes_option;
%if &page_status ne 200 %then %do;
%put ERROR: SAS Clinical Acceleration Macro: Cannot get the members of &ca_group at &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%else %let ca_isgroupmember=&found;
%mend;
