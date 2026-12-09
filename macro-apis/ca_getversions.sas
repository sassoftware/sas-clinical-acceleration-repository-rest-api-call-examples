/**********************************************************************************************/
/* Title :  ca_getVersions                                                                    */
/*                                                                                            */
/* Description :                                                                              */
/* This program is used to get the version history of a specified repository file.            */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path         : The path for the file to get the version history of                 */
/*      sas_dsname      : Name of the output data set (Default: WORK.CAGETVERSIONS)           */
/*                                                                                            */
/* Output :                                                                                   */
/*      Message in the SAS log, SAS data set containing one row per file version.             */
/*      Macro variable CA_VERSIONS_TOTALCOUNT containing the number of versions.              */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getVersions                                                                               */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getVersions                   */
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
%macro ca_getVersions(
  ca_path=,
  sas_dsname=work.caGetVersions
  );

%local BASE_URI item_id message remediation notes_option;
%global ca_versions_totalcount;
%let ca_versions_totalcount=;

%if "&sas_dsname" EQ "" %then %let sas_dsname=work.caGetVersions;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;

/* Remove any previous output so a failed call cannot leave stale results */
%if %sysfunc(exist(&sas_dsname)) %then %do;
proc datasets nolist nowarn library=%scan(work.&sas_dsname,-2,.);
    delete %scan(&sas_dsname,-1,.);
quit;
%end;

%if %length(%superq(ca_path)) = 0 %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: ca_path is required, get versions unsuccessful.;
%return;
%end;

    /* Base URI for the service call */
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* get item id *************/
filename cagvitem temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(ca_path)))"
out=cagvitem;
run;
libname cagvitem json fileref=cagvitem;
%let item_id = null;
%let message = ;
%let remediation = ;
data _null_;
    set cagvitem.alldata;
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
libname cagvitem clear;
filename cagvitem clear;

%if "&item_id" = "null" %then %do;
OPTIONS &notes_option;
%put ERROR: SAS Clinical Acceleration Macro: Item not found, get versions unsuccessful.;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%return;
%end;

/********* get versions of file using id **********/
/* The versions collection is not paged: every version is returned in one response */
filename cagvvers temp;
proc http
method="GET"
oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/items/&item_id./versions"
out=cagvvers;
run;
libname cagvvers json fileref=cagvvers;
%if &SYS_PROCHTTP_STATUS_CODE ne 200 %then %do;
data _null_;
    set cagvvers.alldata;
    if p1 = "remediation" then do;
    call symputx('remediation', value);
    end;
    if p1 = "message" then do;
    call symputx('message', value);
    end;
run;
%end;
%else %do;
data _null_;
    set cagvvers.root;
    call symputx('ca_versions_totalcount', count, 'g');
run;
%if %sysfunc(exist(cagvvers.items)) %then %do;
data &sas_dsname;
    set cagvvers.items(drop=ordinal_:);
run;
%end;
%end;
libname cagvvers clear;
filename cagvvers clear;

OPTIONS &notes_option;
%if &SYS_PROCHTTP_STATUS_CODE ne 200 %then %do;
%put ERROR: SAS Clinical Acceleration Macro: Cannot get versions of &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%end;
%else %do;
%put NOTE: SAS Clinical Acceleration Macro: Returned &ca_versions_totalcount version(s) of &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: Results written to &sas_dsname;
%end;
%mend;