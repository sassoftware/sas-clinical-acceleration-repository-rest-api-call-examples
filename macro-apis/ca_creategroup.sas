/**********************************************************************************************/
/* Title :  ca_createGroup                                                                    */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to create a Clinical Repository group in a context.                     */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the owning context                                      */
/*      ca_group        : The name of the group                                               */
/*      ca_description  : An optional description for the group                              */
/*                                                                                            */
/* Output :                                                                                   */
/*      Message in the SAS log and the macro variables CA_GROUPID and CA_GROUP_STATUS.        */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  createGroup                                                                               */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/createGroup                   */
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
%macro ca_createGroup(
  ca_path=,
  ca_group=,
  ca_description=
  );

%local BASE_URI notes_option group_http_status context_id item_id
       message remediation details_count i;
%global ca_groupid ca_group_status;
%let ca_groupid=;
%let ca_group_status=;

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
%if &SYS_PROCHTTP_STATUS_CODE = 200 %then %do;
libname cgitem json fileref=cgitem;
data _null_;
    set cgitem.alldata;
    if p1="id" then call symputx('item_id',value);
run;
libname cgitem clear;
%end;
filename cgitem clear;

%if "&item_id"="null" %then %do;
OPTIONS &notes_option;
%let ca_group_status=CONTEXTNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Context &ca_path does not exist or is not accessible.;
%return;
%end;
%let context_id=&item_id;

/********* create the group *************/
filename cgresp temp;
proc http
method="POST"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=cgresp
query=(
    "contextId"="&context_id"
    "name"="&ca_group"
    %if %length(%superq(ca_description)) %then %do; "description"="&ca_description" %end;
    );
headers
    "Accept"="application/json, application/vnd.sas.clinical.group"
    "Content-Type"="application/json"
    ;
run;
%let group_http_status=&SYS_PROCHTTP_STATUS_CODE;

libname cgresp json fileref=cgresp;
%let message=;
%let remediation=;
%let details_count=0;
%if &group_http_status=201 %then %do;
data _null_;
    set cgresp.root;
    call symputx('ca_groupid',id,'g');
run;
%end;
%else %if &group_http_status ne 409 %then %do;
data _null_;
    set cgresp.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%end;
libname cgresp clear;
filename cgresp clear;

OPTIONS &notes_option;
%if &group_http_status=201 %then %do;
%let ca_group_status=CREATED;
%put NOTE: SAS Clinical Acceleration Macro: Group was created: &ca_group at &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: Group id: &ca_groupid;
%end;
%else %if &group_http_status=409 %then %do;
%let ca_group_status=EXISTS;
%put NOTE: SAS Clinical Acceleration Macro: Group already exists: &ca_group at &ca_path;
%end;
%else %do;
%let ca_group_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Group not created: &ca_group at &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;