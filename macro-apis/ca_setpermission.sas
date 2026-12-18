/**********************************************************************************************/
/* Title :  ca_setPermission                                                                  */
/*                                                                                            */
/* Description :                                                                              */
/* This macro is used to set or remove the permissions of one principal on a repository item. */
/* An entry is added to the ACL when the principal is not on it, updated when it is, and      */
/* removed when ca_remove=Y.                                                                  */
/*                                                                                            */
/* Macro Parameters :                                                                         */
/*      ca_path             : The path of the repository item                                 */
/*      ca_current          : TRUE for Current permissions or FALSE for Default permissions   */
/*                            (Default: TRUE)                                                 */
/*      ca_principal        : The user id or group name. Not used for OWNER or MEMBERS        */
/*      ca_principal_type   : USER, GROUP, OWNER or MEMBERS (Default: USER)                   */
/*      ca_principal_path   : The context path where the group is defined                     */
/*                            (Default: ca_path)                                              */
/*      ca_read             : ALLOW, DENY or UNSET. Blank is UNSET                            */
/*      ca_write            : ALLOW, DENY or UNSET. Blank is UNSET                            */
/*      ca_delete           : ALLOW, DENY or UNSET. Blank is UNSET                            */
/*      ca_admin            : ALLOW, DENY or UNSET. Blank is UNSET                            */
/*      ca_remove           : Y removes the principal from the ACL (Default: N)               */
/*                                                                                            */
/* Output :                                                                                   */
/*      Message in the SAS log and the macro variable CA_PERMISSION_STATUS containing ADDED,  */
/*      UPDATED, UNCHANGED, REMOVED, NOTINACL, INVALID, PATHNOTFOUND, PRINCIPALNOTFOUND or    */
/*      ERROR.                                                                                */
/*                                                                                            */
/* CA REST APIs Used    :                                                                     */
/*  getRepositoryItemByPath                                                                   */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath       */
/*  getRepositoryItems                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems            */
/*  getGroupsByContext                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext            */
/*  getItemPermissions                                                                        */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/getItemPermissions            */
/*  patchItemPermissions                                                                      */
/*    https://developer.sas.com/rest-apis/clinicalRepository-v3/patchItemPermissions          */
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
%macro ca_setPermission(
  ca_path=,
  ca_current=TRUE,
  ca_principal=,
  ca_principal_type=USER,
  ca_principal_path=,
  ca_read=,
  ca_write=,
  ca_delete=,
  ca_admin=,
  ca_remove=N
  );

%local BASE_URI notes_option casp_current casp_type casp_typeid casp_pid casp_ppath
       casp_item casp_inacl casp_section casp_remove casp_r casp_w casp_d casp_a casp_i
       casp_v casp_http casp_cur_r casp_cur_w casp_cur_d casp_cur_a casp_owner
       casp_hasentries casp_dsid casp_rc item_count group_context_id group_count
       message remediation details_count i;
%global ca_permission_status;
%let ca_permission_status=;
%let casp_current=%upcase(&ca_current);
%let casp_type=%upcase(&ca_principal_type);
%let casp_remove=%upcase(&ca_remove);

%let casp_r=UNSET;
%let casp_w=UNSET;
%let casp_d=UNSET;
%let casp_a=UNSET;
%if %length(%superq(ca_read))>0 %then %let casp_r=%upcase(&ca_read);
%if %length(%superq(ca_write))>0 %then %let casp_w=%upcase(&ca_write);
%if %length(%superq(ca_delete))>0 %then %let casp_d=%upcase(&ca_delete);
%if %length(%superq(ca_admin))>0 %then %let casp_a=%upcase(&ca_admin);

/********* validation *************/
%if %length(%superq(ca_path))=0 %then %do;
%let ca_permission_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_path is required.;
%return;
%end;
%if &casp_current ne TRUE and &casp_current ne FALSE %then %do;
%let ca_permission_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_current must be TRUE or FALSE.;
%return;
%end;
%if &casp_type ne USER and &casp_type ne GROUP and &casp_type ne OWNER and &casp_type ne MEMBERS %then %do;
%let ca_permission_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_principal_type must be USER, GROUP, OWNER or MEMBERS.;
%return;
%end;
%if (&casp_type=USER or &casp_type=GROUP) and %length(%superq(ca_principal))=0 %then %do;
%let ca_permission_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: ca_principal is required for USER and GROUP.;
%return;
%end;
%if &casp_remove=Y and (&casp_type=OWNER or &casp_type=MEMBERS) %then %do;
%let ca_permission_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: the Owner and Members entries cannot be removed.;
%return;
%end;
%do casp_i=1 %to 4;
%let casp_v=%scan(&casp_r &casp_w &casp_d &casp_a,&casp_i);
%if &casp_v ne ALLOW and &casp_v ne DENY and &casp_v ne UNSET %then %do;
%let ca_permission_status=INVALID;
%put ERROR: SAS Clinical Acceleration Macro: permissions must be ALLOW, DENY or UNSET (got &casp_v).;
%return;
%end;
%end;

%let notes_option=%sysfunc(getoption(notes));
OPTIONS NONOTES;
%let BASE_URI=%sysfunc(getoption(servicesbaseurl));

/********* principal id for users and groups *************/
%if &casp_type=USER %then %do;
%let casp_pid=&ca_principal;
%let casp_typeid=user;
%end;
%else %if &casp_type=GROUP %then %do;
%let casp_ppath=&ca_principal_path;
%if %length(%superq(ca_principal_path))=0 %then %let casp_ppath=&ca_path;
filename spctx temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/paths?path=%qsysfunc(urlencode(%superq(casp_ppath)))"
out=spctx;
run;
%let group_context_id=null;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname spctx json fileref=spctx;
data _null_;
    set spctx.alldata;
    if p1="id" then call symputx('group_context_id',value);
run;
libname spctx clear;
%end;
filename spctx clear;

%let group_count=0;
%if "&group_context_id" ne "null" %then %do;
filename spgrp temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/groups"
out=spgrp
query=("contextId"="&group_context_id" "filter"="eq(name,'&ca_principal')");
headers "Accept"="application/json, application/vnd.sas.collection";
run;
%if &SYS_PROCHTTP_STATUS_CODE=200 %then %do;
libname spgrp json fileref=spgrp;
data _null_;
    set spgrp.root;
    call symputx('group_count',count,'l');
run;
%if &group_count=1 %then %do;
data _null_;
    set spgrp.items;
    call symputx('casp_pid',id,'l');
run;
%end;
libname spgrp clear;
%end;
filename spgrp clear;
%end;

%if &group_count ne 1 %then %do;
OPTIONS &notes_option;
%let ca_permission_status=PRINCIPALNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Group &ca_principal not found at &casp_ppath;
%return;
%end;
%let casp_typeid=group;
%end;

/********* get the item id *************/
%let item_count=0;
%let casp_item=;
filename spitem temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/items?filter=eq(path,'%qsysfunc(urlencode(%superq(ca_path)))')"
out=spitem;
headers "Accept"="application/json, application/vnd.sas.clinical.limited.collection";
run;
libname spitem json fileref=spitem;
data _null_;
    set spitem.root;
    call symputx('item_count',count,'l');
run;
%if &item_count=1 %then %do;
data _null_;
    set spitem.items;
    call symputx('casp_item',id,'l');
run;
%end;
libname spitem clear;
filename spitem clear;

%if &item_count ne 1 %then %do;
OPTIONS &notes_option;
%let ca_permission_status=PATHNOTFOUND;
%put ERROR: SAS Clinical Acceleration Macro: Path &ca_path does not exist or is not accessible.;
%return;
%end;

/********* get the ACL: shows whether the principal is on it *************/
%let casp_owner=;
%let message=;
%let remediation=;
%let details_count=0;
filename spperm temp;
proc http method="GET" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/items/&casp_item/permissions"
out=spperm
query=("current"="%lowcase(&casp_current)");
headers "Accept"="application/json";
run;
%let casp_http=&SYS_PROCHTTP_STATUS_CODE;
libname spperm json fileref=spperm;

%if &casp_http ne 200 %then %do;
data _null_;
    set spperm.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
libname spperm clear;
filename spperm clear;
OPTIONS &notes_option;
%let ca_permission_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Could not read the permissions of &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%return;
%end;

data _null_;
    set spperm.alldata;
    if p1='owner' and p2='id' then call symputx('casp_owner',value,'l');
run;

/* an empty entries array can give an ENTRIES table without permission columns */
%let casp_hasentries=0;
%if %sysfunc(exist(spperm.entries)) %then %do;
%let casp_dsid=%sysfunc(open(spperm.entries));
%if &casp_dsid > 0 %then %do;
%if %sysfunc(varnum(&casp_dsid,readPermission)) > 0 %then %let casp_hasentries=1;
%let casp_rc=%sysfunc(close(&casp_dsid));
%end;
%end;

%if &casp_hasentries=1 %then %do;
/* each entry principal is a nested object, so it is in its own table */
proc sql;
    create table work._casp_raw as
    select p.id,
           p.typeId,
           e.readPermission,
           e.writePermission,
           e.deletePermission,
           e.adminPermission
    from spperm.entries e
         left join spperm.entries_principal p
         on e.ordinal_entries = p.ordinal_entries
    order by e.ordinal_entries;
quit;
%end;
libname spperm clear;
filename spperm clear;

data work._casp_perm;
    length id               $200
           typeId           $20
           readPermission   $10
           writePermission  $10
           deletePermission $10
           adminPermission  $10;
%if &casp_hasentries=1 %then %do;
    set work._casp_raw;
%end;
%else %do;
    stop;
%end;
run;
%if &casp_hasentries=1 %then %do;
proc datasets lib=work nolist nowarn;
    delete _casp_raw;
quit;
%end;

%if &casp_type=OWNER %then %do;
%let casp_pid=&casp_owner;
%let casp_typeid=aclOwner;
%end;
%else %if &casp_type=MEMBERS %then %do;
/* on a folder the Members id is not the folder id, so take it from the ACL */
%let casp_typeid=aclMembers;
%let casp_pid=;
data _null_;
    set work._casp_perm;
    where typeId="aclMembers";
    call symputx('casp_pid', strip(id), 'L');
    stop;
run;
%if %length(%superq(casp_pid))=0 %then %do;
proc datasets lib=work nolist nowarn;
    delete _casp_perm;
quit;
OPTIONS &notes_option;
%let ca_permission_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: No Members entry found on the ACL of &ca_path;
%return;
%end;
%end;

/********* is the principal on the ACL, and what does it have now? *************/
%let casp_inacl=0;
%let casp_cur_r=;
%let casp_cur_w=;
%let casp_cur_d=;
%let casp_cur_a=;
data _null_;
    set work._casp_perm;
    where id="&casp_pid" and typeId="&casp_typeid";
    call symputx('casp_inacl', 1, 'L');
    call symputx('casp_cur_r', upcase(strip(readPermission)),   'L');
    call symputx('casp_cur_w', upcase(strip(writePermission)),  'L');
    call symputx('casp_cur_d', upcase(strip(deletePermission)), 'L');
    call symputx('casp_cur_a', upcase(strip(adminPermission)),  'L');
    stop;
run;
proc datasets lib=work nolist nowarn;
    delete _casp_perm;
quit;

%if &casp_remove=Y %then %do;
%if &casp_inacl=0 %then %do;
OPTIONS &notes_option;
%let ca_permission_status=NOTINACL;
%put NOTE: SAS Clinical Acceleration Macro: &ca_principal is not on the ACL of &ca_path;
%return;
%end;
%let casp_section=removals;
%end;
%else %if &casp_inacl=1 %then %do;
/* CA rejects an update that changes nothing */
%if &casp_cur_r=&casp_r and &casp_cur_w=&casp_w
    and &casp_cur_d=&casp_d and &casp_cur_a=&casp_a %then %do;
OPTIONS &notes_option;
%let ca_permission_status=UNCHANGED;
%put NOTE: SAS Clinical Acceleration Macro: &casp_typeid &casp_pid on &ca_path already has these permissions;
%return;
%end;
%let casp_section=updates;
%end;
%else %let casp_section=additions;

/********* change the ACL *************/
filename spbody temp;
data _null_;
    file spbody;
    length b $1000;
%if &casp_section=removals %then %do;
    b=cats('{"version":1,"removals":[{"id":"', symget('casp_pid'),
           '","typeId":"', symget('casp_typeid'), '"}]}');
%end;
%else %do;
    b=cats('{"version":1,"', symget('casp_section'),
           '":[{"version":1,"principal":{"version":1,"id":"', symget('casp_pid'),
           '","typeId":"', symget('casp_typeid'), '"},',
           '"readPermission":"',   symget('casp_r'), '",',
           '"writePermission":"',  symget('casp_w'), '",',
           '"deletePermission":"', symget('casp_d'), '",',
           '"adminPermission":"',  symget('casp_a'), '"}]}');
%end;
    put b;
run;

filename spresp temp;
proc http method="PATCH" oauth_bearer=sas_services
url="&BASE_URI./clinicalRepository/repository/items/&casp_item/permissions"
in=spbody
out=spresp
query=("current"="%lowcase(&casp_current)");
headers
    "Accept"="application/json, application/vnd.sas.clinical.permissions"
    "Content-Type"="application/json"
    ;
run;
%let casp_http=&SYS_PROCHTTP_STATUS_CODE;

libname spresp json fileref=spresp;
%let message=;
%let remediation=;
%let details_count=0;
%if &casp_http ne 200 %then %do;
data _null_;
    set spresp.alldata;
    if p1="remediation" then call symputx('remediation',value);
    if p1="message" then call symputx('message',value);
    if p1="details" and p=2 then do;
    call symputx('details_count',input(substr(p2,8),8.),'L');
    call symputx(p2,value,'L');
    end;
run;
%end;
libname spresp clear;
filename spresp clear;
filename spbody clear;

OPTIONS &notes_option;
%if &casp_http=200 %then %do;
%if &casp_section=removals %then %let ca_permission_status=REMOVED;
%else %if &casp_section=updates %then %let ca_permission_status=UPDATED;
%else %let ca_permission_status=ADDED;
%put NOTE: SAS Clinical Acceleration Macro: &ca_permission_status &casp_typeid &casp_pid on &ca_path (current=&casp_current);
%end;
%else %do;
%let ca_permission_status=ERROR;
%put ERROR: SAS Clinical Acceleration Macro: Permissions not set on &ca_path;
%put NOTE: SAS Clinical Acceleration Macro: &message;
%put NOTE: SAS Clinical Acceleration Macro: &remediation;
%do i=1 %to &details_count;
%put NOTE: SAS Clinical Acceleration Macro: &&details&i;
%end;
%end;
%mend;
