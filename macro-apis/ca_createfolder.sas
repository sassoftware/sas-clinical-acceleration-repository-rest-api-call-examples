/**********************************************************************************************/
/* Title :  ca_createFolder                                                                   */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to create a folder at a specified path. Any missing parent folders are  */
/* created first. The top-level path, such as a repository, must already exist.               */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path of the folder to create                                    */
/*      level           : Internal recursion counter. Do not set. (Default: 1)                */
/*                                                                                            */
/* Output :                                                                                   */
/*      Message in the SAS log and the macro variable CA_FOLDERID containing the id of the    */
/*      folder that was created.                                                              */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItems                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems            */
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
%macro ca_createFolder(
  ca_path=,
  level=1
  );

%local BASE_URI notes_option ca_parent ca_child ca_parent_id parent_count
       http_status message remediation details_count i;
%global ca_folderid;
%let ca_folderid=;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

%let ca_parent=%substr(&ca_path,1,%sysfunc(find(&ca_path,/,-%length(&ca_path)))-1);
%let ca_child=%scan(&ca_path,-1,/);

/********* get parent folder id *************/
%let parent_count=0;
%let ca_parent_id=;
filename cfitem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/items?filter=eq(path,'%qsysfunc(urlencode(%superq(ca_parent)))')"
out=cfitem;
headers "Accept"="application/json, application/vnd.sas.clinical.limited.collection";
run;
libname cfitem json fileref=cfitem;
data _null_;
    set cfitem.root;
    call symputx('parent_count',count,'l');
run;
%if &parent_count=1 %then %do;
data _null_;
    set cfitem.items;
    call symputx('ca_parent_id',id,'l');
run;
%end;
libname cfitem clear;
filename cfitem clear;

/********* return if the repository does not exist *************/
%if &parent_count=0 and %sysfunc(count(&ca_parent,/))<=1 %then %do;
OPTIONS &notes_option;
%put ERROR: &SYSMACRONAME: Repository or top-level path &ca_parent does not exist or is not accessible.;
%return;
%end;

/********* create any missing parent folders *************/
%if &parent_count=0 %then %do;
OPTIONS &notes_option;
%ca_createFolder(ca_path=%str(&ca_parent), level=%eval(&level + 1));
OPTIONS NONOTES;
%let ca_parent_id=&ca_folderid;
%end;

/********* create the folder *************/
filename cfresp temp;
proc http method="POST" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/items/&ca_parent_id/children"
out=cfresp
query=("name"="&ca_child" "type"="FOLDER");
headers "Accept"="application/json, application/vnd.sas.clinical.repository.container";
run;
%let http_status=&SYS_PROCHTTP_STATUS_CODE;

libname cfresp json fileref=cfresp;
%let message=;
%let remediation=;
%let details_count=0;
%if &http_status=201 %then %do;
data _null_;
    set cfresp.root;
    call symputx('ca_folderid',id,'g');
run;
%end;
%else %do;
data _null_;
    set cfresp.alldata;
    if strip(p1)="message" then call symputx('message',value,'l');
    if strip(p1)="remediation" then call symputx('remediation',value,'l');
    if strip(p1)="details" then do;
    if substr(p2,1,7)="details" then call symputx(p2,value,'l');
    call symputx('details_count',substr(p2,8),'l');
    end;
run;
%end;
libname cfresp clear;
filename cfresp clear;

OPTIONS &notes_option;
%if &http_status=201 %then %do;
%put NOTE: SAS Clinical Acceleration Macro: Folder was created: &ca_path;
%end;
%else %do;
%put ERROR: &SYSMACRONAME: PROC HTTP STATUS: &http_status;
%put ERROR: &SYSMACRONAME: message: &message;
%put ERROR: &SYSMACRONAME: remediation: &remediation;
%do i=1 %to &details_count;
%put ERROR: &SYSMACRONAME: details: &&details&i;
%end;
%end;
%mend;
