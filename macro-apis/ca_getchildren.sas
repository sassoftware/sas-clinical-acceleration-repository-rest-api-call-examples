/**********************************************************************************************/
/* Title :  ca_getChildren                                                                    */
/*                                                                                            */ 
/* Description :                                                                              */
/* This program is used to get the children of a specified repository item.                   */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path for the item to get children of                            */
/*      sas_dsname      : Name of the output dataset (Default: WORK.CAGETCHILDREN)            */
/*                                                                                            */
/* Output : 																				  */
/*		Message in the SAS log, SAS data set containing children information.  		     	  */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItems                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems            */
/*  getRepositoryChildrenByParent                                                             */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryChildrenByParent */
/*                                                                                            */
/* Version  :                                                                                 */
/* Since 2026.09                                                                              */
/*                                                                                            */
/*  YAML File            :                                                             		  */
/*     https://developer.sas.com/rest-apis/clinicalRepository/putRepositoryItemContent 		  */
/*                                                                                     	      */
/* Copyright 2026, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.                   */
/* SPDX-License-Identifier: Apache-2.0                                                 	      */
/**********************************************************************************************/
%macro ca_getchildren(
  ca_path=,
  sas_dsname=work.caGetChildren
  ) /des='Get a list of the items in a folder in SAS Clinical Acceleration.';

  %if "&sas_dsname" EQ "" %then %let sas_dsname=work.caGetChildren;

  /* Base URI for the service call */
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* get item id *************/
filename item_id temp;
OPTIONS NONOTES;
proc http 
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=&ca_path"
out=item_id;
run;
libname item_id json;
%let item_id = null;
%let message = ;
%let remediation = ;
data _null_;
    set item_id.alldata;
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
OPTIONS NOTES;
%if "&item_id" = "null" %then %do;
%put ERROR: SAS Clinical Acceleration Macro: Item not found, get children unsuccessful.;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%end;
/********* get children of item using id, one page at a time **********/
%if "&item_id" ne "null" %then %do;
%let page_size = 500;
%let page_start = 0;
%let total_count = 0;
%let more_pages = 1;
%if %sysfunc(exist(&sas_dsname)) %then %do;
proc sql;
    drop table &sas_dsname;
quit;
%end;
%do %while(&more_pages = 1);
filename children temp;
OPTIONS NONOTES;
proc http 
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/items/&item_id./children"
query=("start"="&page_start" "limit"="&page_size")
out=children;
run;
%if &SYS_PROCHTTP_STATUS_CODE ne 200 %then %do;
%let more_pages = 0;
OPTIONS NOTES;
%put ERROR: SAS Clinical Acceleration Macro: Get children failed, HTTP status &SYS_PROCHTTP_STATUS_CODE..;
%end;
%else %do;
libname children json;
data _null_;
    set children.root;
    call symputx('total_count', count);
run;
proc append base=&sas_dsname data=children.ALLDATA force nowarn;
run;
libname children clear;
%let page_start = %eval(&page_start + &page_size);
%if &page_start >= &total_count %then %let more_pages = 0;
%end;
filename children clear;
%end;
OPTIONS NOTES;
%put NOTE: SAS Clinical Acceleration Macro: Returned a list of items in &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: Results written to &sas_dsname;
%end;
libname item_id clear;
%mend;