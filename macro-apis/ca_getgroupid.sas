/**********************************************************************************************/
/* Title :  ca_getGroupId                                                                    */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to get the id of a named group in a specified context.                  */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the context                                             */
/*      ca_group        : The name of the group                                               */
/*                                                                                            */
/* Output :                                                                                   */
/*      Macro variable CA_GROUPID containing the group id.                                    */
/*      Macro variable CA_GROUP_EXISTS containing 1 if found and 0 if not found.              */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getGroupsByContext                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext            */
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
%macro ca_getGroupId(
  ca_path=,
  ca_group=
  );

%local BASE_URI notes_option item_id group_http_status message remediation details_count i;
%global ca_group_exists ca_groupid;
%let ca_group_exists=0;
%let ca_groupid=;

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
%let item_id=null;
%let message=;
%let remediation=;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname cgitem json fileref=cgitem;
data _null_;
    set cgitem.alldata;
    if p1="id" then call symputx('item_id',value);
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

%if "&item_id"="null" %then %do;
OPTIONS &notes_option;
%put NOTE: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%return;
%end;

/********* get group id *************/
filename cggrp temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=cggrp
query=(
    "contextId"="&item_id"
    "filter"="eq(name,'&ca_group')"
    );
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%let group_http_status=&SYS_PROCHTTP_STATUS_CODE;

libname cggrp json fileref=cggrp;
%let message=;
%let remediation=;
%let details_count=0;
%if &group_http_status=200 %then %do;
data _null_;
    set cggrp.root;
    call symputx('ca_group_exists',count,'g');
run;
%if &ca_group_exists=1 %then %do;
data _null_;
    set cggrp.items;
    call symputx('ca_groupid',id,'g');
run;
%end;
%end;
%else %do;
data _null_;    set cggrp.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%end;
libname cggrp clear;
filename cggrp clear;

OPTIONS &notes_option;
%if &group_http_status ne 200 %then %do;
%put ERROR: SAS Clinical Acceleration Macro: Cannot get group id for &ca_group in &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;