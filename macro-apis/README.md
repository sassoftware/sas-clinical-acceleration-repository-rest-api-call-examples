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

## ca_createRole
### Description:
This macro is used to create a role at a specified context. An existing assigned or inherited role is left unchanged.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getRolesByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext)

[createRole](https://developer.sas.com/rest-apis/clinicalRepository-v3/createRole)
### Macro Parameters:
ca_path : The path of the context
ca_role : The name of the role
### Output:
Message in the SAS log and the macro variables CA_ROLEID and CA_ROLE_STATUS. CA_ROLE_STATUS contains CREATED, EXISTS, INVALID, CONTEXTNOTFOUND or ERROR.
##### Successful log message:
```
NOTE: SAS Clinical Acceleration Macro: Role was created: StudyRole at /TopContext/Study1
NOTE: SAS Clinical Acceleration Macro: Role id: <role-id>
```
##### Existing role log message:
```
NOTE: SAS Clinical Acceleration Macro: Role StudyRole already exists at /TopContext/Study1
```
##### Unsuccessful log message:
```
ERROR: SAS Clinical Acceleration Macro: Context /MissingContext does not exist or is not accessible.
```
### Example Call:
```
%ca_createRole(ca_path=/TopContext/Study1, ca_role=StudyRole);
```

## ca_createInheritedRole
### Description:
This macro inherits a role into a context from the role of the same name assigned at its immediate parent context. The parent role may be defined or inherited.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getRolesByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext)

[createInheritedRoles](https://developer.sas.com/rest-apis/clinicalRepository-v3/createInheritedRoles)
### Macro Parameters:
ca_path : The path of the context receiving the inherited role
ca_role : The name of the role to inherit
### Output:
Message in the SAS log and the macro variables CA_ROLEID and CA_ROLE_STATUS. CA_ROLE_STATUS contains CREATED, EXISTS, INVALID, CONTEXTNOTFOUND, PARENTROLENOTFOUND or ERROR.
### Example Call:
```
%ca_createInheritedRole(ca_path=/TopContext/Study1, ca_role=StudyRole);
```

## ca_getRoleId
### Description:
This macro is used to get the id of a named role at a specified context. The role can be assigned at the context or inherited by it. Role names are case-sensitive.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getRolesByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext)
### Macro Parameters:
ca_path : The path of the context  
ca_role : The name of the role
### Output:
The macro variables CA_ROLEID, CA_ROLE_EXISTS, CA_ROLE_INHERITED and CA_ROLE_DEFINEDCONTEXTID. CA_ROLE_EXISTS is 1 when found and 0 otherwise. CA_ROLE_INHERITED is 1 if the role is inherited and 0 if it is assigned at the context. CA_ROLE_DEFINEDCONTEXTID contains the id of the context where the role is defined.
### Example Call:
```
%ca_getRoleId(ca_path=/TopContext/Study1, ca_role=StudyRole);
```

## ca_addRoleMember
### Description:
This macro is used to add a user or group to a role at a specified context. The role can be assigned at the context or inherited by it.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getRolesByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext)

[getGroupsByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext)

[getRole](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRole)

[patchRoleMembers](https://developer.sas.com/rest-apis/clinicalRepository-v3/patchRoleMembers)
### Macro Parameters:  
ca_path : The path of the context  
ca_role : The name of the role  
ca_member : The user id or group name  
ca_member_type : USER or GROUP (Default: USER)  
ca_member_path : The context path containing a group member (Default: the value of ca_path)
### Output:
Message in the SAS log and the macro variable CA_ROLEMEMBER_STATUS containing ADDED, EXISTS, INVALID, ROLENOTFOUND, MEMBERNOTFOUND or ERROR.
##### Successful log message:
```
NOTE: SAS Clinical Acceleration Macro: Added StudyGroup to role StudyRole at /TopContext/Study1
```
##### Existing member log message:
```
NOTE: SAS Clinical Acceleration Macro: StudyGroup is already a member of role StudyRole
```
### Example Calls:
```
%ca_addRoleMember(ca_path=/TopContext/Study1, ca_role=StudyRole, ca_member=exampleUser);
%ca_addRoleMember(ca_path=/TopContext/Study1, ca_role=StudyRole, ca_member=StudyGroup, ca_member_type=GROUP);
```

## ca_addRolePrivilege
### Description:
This macro is used to add a privilege to a role at a specified context. The role can be assigned at the context or inherited by it.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getRolesByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext)

[getRole](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRole)

[patchRolePrivileges](https://developer.sas.com/rest-apis/clinicalRepository-v3/patchRolePrivileges)
### Macro Parameters:  
ca_path : The path of the context  
ca_role : The name of the role  
ca_privilege : The id of the privilege, for example PRIVILEGE_SIGN_FILE
### Output:
Message in the SAS log and the macro variable CA_ROLEPRIVILEGE_STATUS containing ADDED, EXISTS, INVALID, ROLENOTFOUND or ERROR.
##### Successful log message:
```
NOTE: SAS Clinical Acceleration Macro: Privilege PRIVILEGE_SIGN_FILE was added to role StudyRole at /TopContext/Study1
```
##### Existing privilege log message:
```
NOTE: SAS Clinical Acceleration Macro: Role StudyRole already has PRIVILEGE_SIGN_FILE
```
### Example Call:
```
%ca_addRolePrivilege(ca_path=/TopContext/Study1, ca_role=StudyRole, ca_privilege=PRIVILEGE_SIGN_FILE);
```

## ca_createFolder
### Description:
This macro is used to create a folder at a specified path. Any missing parent folders are created first. The top-level path, such as a repository, must already exist.
### Clinical Acceleration APIs used:
[getRepositoryItems](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems)

[createRepositoryItem](https://developer.sas.com/rest-apis/clinicalRepository-v3/createRepositoryItem)
### Macro Parameters:
ca_path : The path of the folder to create
### Output:
Message in the SAS log and the macro variable CA_FOLDERID containing the id of the folder that was created.
##### Successful log message:
```
NOTE: SAS Clinical Acceleration Macro: Folder was created: /TopContext/Study1/NewFolder
```
### Example Call:
```
%ca_createFolder(ca_path=/TopContext/Study1/NewFolder);
```

## ca_isContextMember
### Description:
This macro is used to check whether a user or group is a member of a context.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getGroupsByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext)

[getContextMembers](https://developer.sas.com/rest-apis/clinicalRepository-v3/getContextMembers)
### Macro Parameters:  
ca_path : The path of the context  
ca_member : The user id or group name  
ca_member_type : USER or GROUP (Default: USER)  
ca_member_path : The context path where the group is defined
### Output:
The macro variable CA_ISCONTEXTMEMBER containing 1 if the user or group is a member of the context and 0 if not, or if the context or group cannot be found.
### Example Calls:
```
%ca_isContextMember(ca_path=/TopContext/Study1, ca_member=exampleUser);
%ca_isContextMember(ca_path=/TopContext/Study1, ca_member=StudyGroup, ca_member_type=GROUP, ca_member_path=/TopContext);
```

## ca_isGroupMember
### Description:
This macro is used to check whether a user or group is a member of a group.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getGroupsByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext)

[getAssignedGroupMembers](https://developer.sas.com/rest-apis/clinicalRepository-v3/getAssignedGroupMembers)
### Macro Parameters:  
ca_path : The path of the context containing the target group  
ca_group : The name of the target group  
ca_member : The user id or group name  
ca_member_type : USER or GROUP (Default: USER)  
ca_member_path : The context path where a group member is defined
### Output:
The macro variable CA_ISGROUPMEMBER containing 1 if the user or group is a member of the group and 0 if not, or if the context or a group cannot be found.
### Example Calls:
```
%ca_isGroupMember(ca_path=/TopContext/Study1, ca_group=StudyGroup, ca_member=exampleUser);
%ca_isGroupMember(ca_path=/TopContext/Study1, ca_group=StudyGroup, ca_member=OtherGroup, ca_member_type=GROUP, ca_member_path=/TopContext);
```

## ca_isRoleMember
### Description:
This macro is used to check whether a user or group is a member of a role. The role can be assigned at the context or inherited by it. Role names are case-sensitive.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getGroupsByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext)

[getRolesByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRolesByContext)

[getRoleMembers](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRoleMembers)
### Macro Parameters:  
ca_path : The path of the context  
ca_role : The name of the role  
ca_member : The user id or group name  
ca_member_type : USER or GROUP (Default: USER)  
ca_member_path : The context path where the group is defined (Default: ca_path)
### Output:
The macro variable CA_ISROLEMEMBER containing 1 if the user or group is a member of the role and 0 if not, or if the context, role or group cannot be found.
### Example Calls:
```
%ca_isRoleMember(ca_path=/TopContext/Study1, ca_role=StudyRole, ca_member=exampleUser);
%ca_isRoleMember(ca_path=/TopContext/Study1, ca_role=StudyRole, ca_member=StudyGroup, ca_member_type=GROUP);
```

## ca_setPermission
### Description:
This macro is used to set or remove the permissions of one principal on a repository item. An entry is added to the ACL when the principal is not on it, updated when it is, and removed when ca_remove=Y.
### Clinical Acceleration APIs used:
[getRepositoryItemByPath](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItemByPath)

[getRepositoryItems](https://developer.sas.com/rest-apis/clinicalRepository-v3/getRepositoryItems)

[getGroupsByContext](https://developer.sas.com/rest-apis/clinicalRepository-v3/getGroupsByContext)

[getItemPermissions](https://developer.sas.com/rest-apis/clinicalRepository-v3/getItemPermissions)

[patchItemPermissions](https://developer.sas.com/rest-apis/clinicalRepository-v3/patchItemPermissions)
### Macro Parameters:  
ca_path : The path of the repository item  
ca_current : TRUE for Current permissions or FALSE for Default permissions (Default: TRUE)  
ca_principal : The user id or group name. Not used for OWNER or MEMBERS  
ca_principal_type : USER, GROUP, OWNER or MEMBERS (Default: USER)  
ca_principal_path : The context path where the group is defined (Default: ca_path)  
ca_read, ca_write, ca_delete, ca_admin : ALLOW, DENY or UNSET. Blank is UNSET  
ca_remove : Y removes the principal from the ACL (Default: N)
### Output:
Message in the SAS log and the macro variable CA_PERMISSION_STATUS containing ADDED, UPDATED, UNCHANGED, REMOVED, NOTINACL, INVALID, PATHNOTFOUND, PRINCIPALNOTFOUND or ERROR.
##### Successful log message:
```
NOTE: SAS Clinical Acceleration Macro: ADDED user exampleUser on /TopContext/Study1 (current=true)
```
### Example Calls:
```
%ca_setPermission(ca_path=/TopContext/Study1, ca_principal=exampleUser, ca_read=ALLOW, ca_write=ALLOW);
%ca_setPermission(ca_path=/TopContext/Study1, ca_principal=exampleUser, ca_remove=Y);
```
