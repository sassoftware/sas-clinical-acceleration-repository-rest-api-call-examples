/**********************************************************************************************/
/* Title :  ca_isContextMember                                                                */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to check whether a user or group is a member of a context.              */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context                                             */
/*      ca_member       : The user id or group name                                           */
/*      ca_member_type  : USER or GROUP (Default: USER)                                       */
/*      ca_member_path  : The context path where the group is defined                         */
/*                                                                                            */
/* Output :                                                                                   */
/*      Macro variable CA_ISCONTEXTMEMBER containing 1 if the user or group is a member of    */
/*      the context and 0 if not, or if the context or group cannot be found.                 */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getGroupsByContext                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext            */
/*  getContextMembers                                                                         */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getContextMembers             */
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
%macro ca_isContextMember(
  ca_path=,
  ca_member=,
  ca_member_type=USER,
  ca_member_path=
  );

%local BASE_URI notes_option member_type member_id context_id member_context_id
       group_count page_start page_count page_more page_status hasid dsid rc found
       message remediation details_count i;
%global ca_iscontextmember;
%let ca_iscontextmember=0;
%let member_type=%lowcase(&ca_member_type);
%let member_id=&ca_member;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* resolve a group member id *************/
%if "&member_type"="group" %then %do;
filename icitem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_member_path)))"
out=icitem;
run;
%let member_context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname icitem json fileref=icitem;
data _null_;
    set icitem.alldata;
    if p1="id" then call symputx('member_context_id',value);
run;
libname icitem clear;
%end;
filename icitem clear;

%let group_count=0;
%if "&member_context_id" ne "null" %then %do;
filename icgrp temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=icgrp
query=("contextId"="&member_context_id" "filter"="eq(name,'&ca_member')");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname icgrp json fileref=icgrp;
data _null_;
    set icgrp.root;
    call symputx('group_count',count,'l');
run;
%if &group_count=1 %then %do;
data _null_;
    set icgrp.items;
    call symputx('member_id',id,'l');
run;
%end;
libname icgrp clear;
%end;
filename icgrp clear;
%end;

%if &group_count ne 1 %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Group &ca_member not found at &ca_member_path;
%return;
%end;
%end;

/********* get context id *************/
filename icctx temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=icctx;
run;
%let context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname icctx json fileref=icctx;
data _null_;
    set icctx.alldata;
    if p1="id" then call symputx('context_id',value);
run;
libname icctx clear;
%end;
filename icctx clear;

%if "&context_id"="null" %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%return;
%end;

/********* page through the context members *************/
%let found=0;
%let page_start=0;
%let page_count=0;
%let page_more=1;
%let page_status=200;
%let message=;
%let remediation=;
%let details_count=0;
%do %while(&page_more=1);
filename icmem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/memberships/&context_id/members"
out=icmem
query=("start"="&page_start" "limit"="100");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%let page_status=&SYS_PROCHTTP_STATUS_CODE;
libname icmem json fileref=icmem;
%if &page_status ne 200 %then %do;
data _null_;
    set icmem.alldata;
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
    set icmem.root;
    call symputx('page_count',count,'l');
run;
/* an empty collection has an items table without the id column */
%let hasid=0;
%if %sysfunc(exist(icmem.items)) %then %do;
%let dsid=%sysfunc(open(icmem.items));
%if &dsid > 0 %then %do;
%if %sysfunc(varnum(&dsid,id)) > 0 %then %let hasid=1;
%let rc=%sysfunc(close(&dsid));
%end;
%end;
%if &hasid=1 %then %do;
data _null_;
    set icmem.items;
    if id=symget('member_id') and typeId=symget('member_type') then
        call symputx('found',1,'l');
run;
%end;
%let page_start=%eval(&page_start+100);
%if &found=1 %then %let page_more=0;
%else %let page_more=%eval(&page_start < &page_count);
%end;
libname icmem clear;
filename icmem clear;
%end;

OPTIONS &notes_option;
%if &page_status ne 200 %then %do;
%put ERROR: SAS Clinical Acceleration Macro: Cannot get the members of &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%else %let ca_iscontextmember=&found;
%mend;
