# Clincal Acceleration Macros
These macros are meant to be run in a SAS Clinical Acceleration environment. Macros call the [SAS Clinical Acceleration Repository APIs](https://developer.sas.com/rest-apis/clinicalRepository). Download the macro that you are interested in and compile it. Replace the macro parameters in the macro call with the paths to itmes in your environment and run the macro call. 

Many of these macros act on "repository items," which means they can be used on both containers and files. For more information on repository items, see the [Clinical Acceleration documentation](https://go.documentation.sas.com/doc/en/crccdc/v_006/crcug/n0zi6om569oi6cn1u6crb4p4elyi.htm?requestorId=844267aa-c877-446c-b279-21f39ba385cc).

## ca_delete
### Description:
This macro is used to delete a specified item from the repository. The item is moved to the recycle bin.

### Clinical Acceleration APIs used:
[getRepositoryItems](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems)

[deleteRepositoryItem](https://developer.sas.com/rest-apis/clinicalRepository-v3/deleteRepositoryItem)
### Macro Parameters:  
ca_path : The path for the item to be deleted
### Output:
Message in the SAS log (examples below).
##### Sucessful log message:
```
NOTE: SAS Clinical Acceleration Macro: Item was deleted: /TopContext/file.sas
```
##### Unsucessful log message:
```
ERROR: SAS Clinical Acceleration Macro: Item not deleted.
NOTE: SAS Clinical Acceleration Macro: No resource with the path "/TopContext/file.sas" was found.
NOTE: SAS Clinical Acceleration Macro: Either the path is incorrect or the desired resource does not exist.
```
### Example Call:
```
%ca_delete(ca_path=/TopContext/file.sas);
```

## ca_exists
### Description:
This macro is used to indicate whether a repository item exists.
### Clinical Acceleration APIs used:
[getRepositoryItems](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems)
### Macro Parameters:  
ca_path : The path for the item to check existence of
### Output:
Message in the SAS log.
##### Sucessful log message:
```
NOTE: The item exists: /TopContext/file.sas
```
##### Unsucessful log message:
```
NOTE: SAS Clinical Acceleration Macro: No resource with the path "/TopContext/file.sas" was found.
NOTE: SAS Clinical Acceleration Macro: Either the path is incorrect or the desired resource does not exist.
```
### Example Call:
```
%ca_exists(ca_path=/TopContext/file.sas);
```

## ca_getChildren
### Description:
This macro is used to get the children of a specified repository item.
### Clinical Acceleration APIs used:
[getRepositoryItems](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems)

[getRepositoryChildrenByParent]( https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryChildrenByParent)
### Macro Parameters:  
ca_path : The path for the item to get children of  
sas_dsname : Name of the output dataset (Default: WORK.CAGETCHILDREN)
### Output:
Message in the SAS log, SAS dataset containing children information.
##### Sucessful log message:
```
NOTE: SAS Clinical Acceleration Macro: Returned a list of items in /Top Context
NOTE: SAS Clinical Acceleration Macro: Results written to work.caGetChildren
```
##### Unsucessful log message:
```
ERROR: SAS Clinical Acceleration Macro: Item not found, get children unsuccessful.
NOTE: SAS Clinical Acceleration Macro: No resource with the path "/Top Context" was found.
NOTE: SAS Clinical Acceleration Macro: Either the path is incorrect or the desired resource does not exist.
```
### Example Calls:
```
%ca_getChildren(ca_path=/TopContext/file.sas);  
%ca_getChildren(ca_path=/TopContext/file.sas, sas_dsname=WORK.CHILDREN);
```

## ca_getProperties
### Description:
This macro is used to get the properties of a specified repository item.
### Clinical Acceleration APIs used:
[getRepositoryItems](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems)
### Macro Parameters:  
ca_path : The path for the item to get properties of   
sas_dsname : Name of the output dataset (Default: WORK.CAGETPROPERTIES)
### Output:
Message in the SAS log, SAS dataset containing properties information.
#### Sucessful log message:
```
NOTE: SAS Clinical Acceleration Macro: Returned properties in /Top Context
NOTE: SAS Clinical Acceleration Macro: Results written to work.caGetProperties
```
##### Unsucessful log message:
```
ERROR: SAS Clinical Acceleration Macro: Cannot get properties.
NOTE: SAS Clinical Acceleration Macro: No resource with the path "/Top Context/" was found.
NOTE: SAS Clinical Acceleration Macro: Either the path is incorrect or the desired resource does not exist.
```
### Example Calls:
```
%ca_getProperties(ca_path=/TopContext/file.sas);  
%ca_getProperties(ca_path=/TopContext/file.sas, sas_dsname=WORK.PROPERTIES);
```

## ca_getType
### Description:
This macro is used to get the type of a specified repository item. 
### Clinical Acceleration APIs used:
[getRepositoryItems](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems)
### Macro Parameters:  
ca_path : The path for the item to get type of
### Output:
Message in the SAS log.
##### Sucessful log message:
```
NOTE: SAS Clinical Acceleration Macro: Returned a type in /Top Context
NOTE: SAS Clinical Acceleration Macro: type: hemlock
```
##### Unsucessful log message:
```
ERROR: SAS Clinical Acceleration Macro: Cannot get type.
NOTE: SAS Clinical Acceleration Macro: No resource with the path "/Top Context" was found.
NOTE: SAS Clinical Acceleration Macro: Either the path is incorrect or the desired resource does not exist.
```
### Example Call:
```
%ca_getType(ca_path= /TopContext);
```

## ca_getVersions
### Description:
This macro is used to get the version history of a specified repository file.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getVersions](https://developer.sas.com/rest-apis/clinicalRepository-v3/getVersions)
### Macro Parameters:  
ca_path : The path for the file to get the version history of  
sas_dsname : Name of the output dataset (Default: WORK.CAGETVERSIONS)
### Output:
Message in the SAS log, SAS dataset containing one row per file version, and the macro variable CA_VERSIONS_TOTALCOUNT containing the number of versions.
##### Sucessful log message:
```
NOTE: SAS Clinical Acceleration Macro: Returned 2 version(s) of /TopContext/file.sas
NOTE: SAS Clinical Acceleration Macro: Results written to work.caGetVersions
```
##### Unsucessful log messages:
```
ERROR: SAS Clinical Acceleration Macro: Item not found, get versions unsuccessful.
NOTE: SAS Clinical Acceleration Macro: No resource with the path "/TopContext/file.sas" was found.
NOTE: SAS Clinical Acceleration Macro: Either the path is incorrect or the desired resource does not exist.
```
```
ERROR: SAS Clinical Acceleration Macro: Cannot get versions of /TopContext
NOTE: SAS Clinical Acceleration Macro: No resource with the specified identifier was found.
NOTE: SAS Clinical Acceleration Macro: Either the identifier is incorrect or the desired resource does not exist.
```
### Example Calls:
```
%ca_getVersions(ca_path=/TopContext/file.sas);  
%ca_getVersions(ca_path=/TopContext/file.sas, sas_dsname=WORK.VERSIONS);
```

## ca_createContext
### Description:
This macro is used to create a context in a specified Clinical Repository location. If the context already exists, it is left unchanged.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[createRepositoryItem](https://developer.sas.com/rest-apis/clinicalRepository-v3/createRepositoryItem)
### Macro Parameters:  
ca_path : The path for the context to be created  
ca_typeid : The context type id  
ca_owner : An optional owner for the context  
ca_description : An optional description for the context
### Output:
Message in the SAS log and the macro variables CA_CONTEXTID and CA_CONTEXT_STATUS.
##### Successful log message:
```
NOTE: SAS Clinical Acceleration Macro: Context was created: /TopContext/Study1
NOTE: SAS Clinical Acceleration Macro: Context id: <context-id>
```
##### Existing context log message:
```
NOTE: SAS Clinical Acceleration Macro: Context already exists: /TopContext/Study1
```
##### Unsuccessful log message:
```
ERROR: SAS Clinical Acceleration Macro: Parent not found, create context unsuccessful.
NOTE: SAS Clinical Acceleration Macro: No resource with the path "/TopContext" was found.
```
### Example Call:
```
%ca_createContext(ca_path=/TopContext/Study1, ca_typeid=level2);
```

## ca_createGroup
### Description:
This macro is used to create a group in a specified Clinical Repository context.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[createGroup](https://developer.sas.com/rest-apis/clinicalRepository-v3/createGroup)
### Macro Parameters:  
ca_path : The path of the owning context  
ca_group : The name of the group  
ca_description : An optional description for the group
### Output:
Message in the SAS log and the macro variables CA_GROUPID and CA_GROUP_STATUS.
##### Successful log message:
```
NOTE: SAS Clinical Acceleration Macro: Group was created: StudyGroup at /TopContext/Study1
NOTE: SAS Clinical Acceleration Macro: Group id: <group-id>
```
##### Existing group log message:
```
NOTE: SAS Clinical Acceleration Macro: Group already exists: StudyGroup at /TopContext/Study1
```
##### Unsuccessful log message:
```
ERROR: SAS Clinical Acceleration Macro: Context /MissingContext does not exist or is not accessible.
```
### Example Calls:
```
%ca_createGroup(ca_path=/TopContext/Study1, ca_group=StudyGroup);
%ca_createGroup(ca_path=/TopContext/Study1, ca_group=StudyGroup, ca_description=Study 1 group);
```

## ca_getGroupId
### Description:
This macro is used to get the id of a named group in a specified context.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getGroupsByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext)
### Macro Parameters:  
ca_path : The path of the context  
ca_group : The name of the group
### Output:
The macro variables CA_GROUPID and CA_GROUP_EXISTS. CA_GROUPID contains the group id when found; CA_GROUP_EXISTS is 1 when found and 0 otherwise.
##### Successful log message:
```
No message is written when the group is found.
```
##### Unsuccessful log message:
```
NOTE: SAS Clinical Acceleration Macro: Context /MissingContext does not exist or is not accessible.
```
### Example Call:
```
%ca_getGroupId(ca_path=/TopContext/Study1, ca_group=StudyGroup);
```

## ca_addContextMember
### Description:
This macro is used to add a user or group member to a specified repository context.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getGroupsByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext)

[getMembership](https://developer.sas.com/rest-apis/clinicalRepository-v3/getMembership)

[patchContextMembers](https://developer.sas.com/rest-apis/clinicalRepository-v3/patchContextMembers)
### Macro Parameters:  
ca_path : The path of the context  
ca_member : The user id or group name  
ca_member_type : USER or GROUP (Default: USER)  
ca_member_path : The context path containing a group member
### Output:
Message in the SAS log and the macro variable CA_CONTEXTMEMBER_STATUS containing ADDED, EXISTS, MEMBERNOTFOUND, CONTEXTNOTFOUND or ERROR.
##### Successful log message:
```
NOTE: SAS Clinical Acceleration Macro: Added group StudyGroup to context /TopContext/Study1
```
##### Existing member log message:
```
NOTE: SAS Clinical Acceleration Macro: StudyGroup is already a member of context /TopContext/Study1
```
### Example Calls:
```
%ca_addContextMember(ca_path=/TopContext/Study1, ca_member=exampleUser);
%ca_addContextMember(ca_path=/TopContext/Study1, ca_member=StudyGroup, ca_member_type=GROUP, ca_member_path=/TopContext);
```

## ca_addGroupMember
### Description:
This macro is used to add a user or group member to a specified group.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getGroupsByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext)

[getGroup](https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroup)

[patchGroupMembers](https://developer.sas.com/rest-apis/clinicalRepository-v3/patchGroupMembers)
### Macro Parameters:  
ca_path : The path of the context containing the target group  
ca_group : The name of the target group  
ca_member : The user id or group name  
ca_member_type : USER or GROUP (Default: USER)  
ca_member_path : The context path containing a group member
### Output:
Message in the SAS log and the macro variable CA_GROUPMEMBER_STATUS containing ADDED, EXISTS, GROUPNOTFOUND, MEMBERNOTFOUND or ERROR.
##### Successful log message:
```
NOTE: SAS Clinical Acceleration Macro: Added group StudyGroup to StudyGroup at /TopContext/Study1
```
##### Existing member log message:
```
NOTE: SAS Clinical Acceleration Macro: StudyGroup is already a member of StudyGroup at /TopContext/Study1
```
### Example Calls:
```
%ca_addGroupMember(ca_path=/TopContext/Study1, ca_group=StudyGroup, ca_member=exampleUser);
%ca_addGroupMember(ca_path=/TopContext/Study1, ca_group=StudyGroup, ca_member=OtherGroup, ca_member_type=GROUP, ca_member_path=/TopContext);
```
