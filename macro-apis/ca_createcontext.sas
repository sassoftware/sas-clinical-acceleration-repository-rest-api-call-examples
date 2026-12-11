/**********************************************************************************************/
/* Title :  ca_createContext                                                                  */
/*                                                                                            */
/* Description :                                                                              */
/* This program is used to create a context in the repository. The parent of the new context  */
/* must already exist. If the context already exists it is left unchanged.                    */
/* A context created directly below the repository root requires the Clinical Administrator   */
/* role.                                                                                      */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path for the context to be created                              */
/*      ca_typeid       : The context type id (for example level1)                            */
/*      ca_owner        : Optional owner of the new context                                   */
/*      ca_description  : Optional description of the new context                             */
/*                                                                                            */
/* Output :                                                                                   */
/*      Message in the SAS log.                                                               */
/*      Macro variable CA_CONTEXTID containing the id of the context.                         */
/*      Macro variable CA_CONTEXT_STATUS containing CREATED, EXISTS, PARENTNOTFOUND,          */
/*      INVALID or ERROR.                                                                     */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  createRepositoryItem                                                                      */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/createRepositoryItem          */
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
%macro ca_createContext(
  ca_path=,
  ca_typeid=,
  ca_owner=,
  ca_description=
  );

%local BASE_URI notes_option cc_path cc_name cc_parent cc_slash cc_parent_id cc_admin
       cc_http_status item_id message remediation details_count i;
%global ca_contextid ca_context_status;
%let ca_contextid=;
%let ca_context_status=;

%if %length(%superq(ca_path)) = 0 %then %do;
%let ca_context_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_path is required, create context unsuccessful.;
%return;
%end;
%if %length(%superq(ca_typeid)) = 0 %then %do;
%let ca_context_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_typeid is required, create context unsuccessful.;
%return;
%end;

/* Remove a trailing slash, then split the path into parent path and context name */
%let cc_path=%qsysfunc(strip(%superq(ca_path)));
%if %length(&cc_path) > 1 and "%qsubstr(&cc_path,%length(&cc_path),1)" = "/" %then
    %let cc_path=%qsubstr(&cc_path,1,%eval(%length(&cc_path)-1));
%let cc_name=%qscan(&cc_path,-1,/);
%let cc_slash=%sysfunc(findc(&cc_path,/,b));
%if &cc_slash <= 1 %then %let cc_parent=/;
%else %let cc_parent=%qsubstr(&cc_path,1,%eval(&cc_slash-1));

%if %length(&cc_name) = 0 %then %do;
%let ca_context_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: No context name in &cc_path, create context unsuccessful.;
%return;
%end;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;

    /* Base URI for the service call */
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* check whether the context already exists *************/
filename ccitem temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(&cc_path))"
out=ccitem;
run;
%let item_id = null;
%if &SYS_PROCHTTP_STATUS_CODE = 200 %then %do;
libname ccitem json fileref=ccitem;
data _null_;
    set ccitem.alldata;
    if p1 = "id" then call symputx('item_id', value);
run;
libname ccitem clear;
%end;
filename ccitem clear;

%if "&item_id" ne "null" %then %do;
OPTIONS &notes_option;
%let ca_contextid=&item_id;
%let ca_context_status=EXISTS;
%put NOTE: SAS Clinical Acceleration Macro: Context already exists: &cc_path;
%return;
%end;

/********* get parent id *************/
/* The repository root is not returned by a path lookup; its item id is 1 and creating */
/* a context directly below it needs the Clinical Administrator authorization header.  */
%if "&cc_parent" = "/" %then %do;
%let cc_parent_id=1;
%let cc_admin=1;
%end;
%else %do;
%let cc_admin=0;
filename ccparnt temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(&cc_parent))"
out=ccparnt;
run;
libname ccparnt json fileref=ccparnt;
%let item_id = null;
%let message = ;
%let remediation = ;
data _null_;
    set ccparnt.alldata;
    if p1 = "id" then do;
    call symputx('item_id', value);
    end;
    if p1 = "remediation" then do;
    call symputx('remediation', value);
    end;
    if p1 = "message" then do;
    call symputx('message', value);
    end;
run;
libname ccparnt clear;
filename ccparnt clear;

%if "&item_id" = "null" %then %do;
OPTIONS &notes_option;
%let ca_context_status=PARENTNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Parent not found, create context unsuccessful.;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%return;
%end;
%let cc_parent_id=&item_id;
%end;

/********* create the context below the parent **********/
filename ccresp temp;
proc http
method="POST"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/items/&cc_parent_id./children"
out=ccresp
query=(
    "name"="&cc_name"
    "type"="CONTEXT"
    "typeId"="&ca_typeid"
    %if %length(%superq(ca_owner)) %then %do; "owner"="&ca_owner" %end;
    %if %length(%superq(ca_description)) %then %do; "description"="&ca_description" %end;
    );
headers
    "Accept"="application/json, application/vnd.sas.clinical.repository.container"
    %if &cc_admin = 1 %then %do; "X-SAS-Clinical-Authorization"="ADMIN" %end;
    ;
run;
%let cc_http_status=&SYS_PROCHTTP_STATUS_CODE;

libname ccresp json fileref=ccresp;
%let message = ;
%let remediation = ;
%let details_count = 0;
%if &cc_http_status = 201 %then %do;
data _null_;
    set ccresp.root;
    call symputx('ca_contextid', id, 'g');
run;
%end;
%else %do;
data _null_;
    set ccresp.alldata;
    if p1 = "remediation" then do;
    call symputx('remediation', value);
    end;
    if p1 = "message" then do;
    call symputx('message', value);
    end;
    if p1 = "details" and p = 2 then do;
    call symputx('details_count', input(substr(p2,8),8.), 'L');
    call symputx(p2, value, 'L');
    end;
run;
%end;
libname ccresp clear;
filename ccresp clear;

OPTIONS &notes_option;
%if &cc_http_status = 201 %then %do;
%let ca_context_status=CREATED;
%put NOTE: SAS Clinical Acceleration Macro: Context was created: &cc_path;
%put NOTE: SAS Clinical Acceleration Macro: Context id: &ca_contextid;
%end;
%else %do;
%let ca_context_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Context not created: &cc_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;
