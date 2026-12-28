part of 'generated.dart';

class UpsertUserProfileVariablesBuilder {
  String username;
  String email;
  String passwordHash;
  String role;
  Optional<String> _displayName = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _profilePictureUrl = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _bio = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _preferredLanguage = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _location = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;  UpsertUserProfileVariablesBuilder displayName(String? t) {
   _displayName.value = t;
   return this;
  }
  UpsertUserProfileVariablesBuilder profilePictureUrl(String? t) {
   _profilePictureUrl.value = t;
   return this;
  }
  UpsertUserProfileVariablesBuilder bio(String? t) {
   _bio.value = t;
   return this;
  }
  UpsertUserProfileVariablesBuilder preferredLanguage(String? t) {
   _preferredLanguage.value = t;
   return this;
  }
  UpsertUserProfileVariablesBuilder location(String? t) {
   _location.value = t;
   return this;
  }

  UpsertUserProfileVariablesBuilder(this._dataConnect, {required  this.username,required  this.email,required  this.passwordHash,required  this.role,});
  Deserializer<UpsertUserProfileData> dataDeserializer = (dynamic json)  => UpsertUserProfileData.fromJson(jsonDecode(json));
  Serializer<UpsertUserProfileVariables> varsSerializer = (UpsertUserProfileVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<UpsertUserProfileData, UpsertUserProfileVariables>> execute() {
    return ref().execute();
  }

  MutationRef<UpsertUserProfileData, UpsertUserProfileVariables> ref() {
    UpsertUserProfileVariables vars= UpsertUserProfileVariables(username: username,email: email,passwordHash: passwordHash,role: role,displayName: _displayName,profilePictureUrl: _profilePictureUrl,bio: _bio,preferredLanguage: _preferredLanguage,location: _location,);
    return _dataConnect.mutation("UpsertUserProfile", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class UpsertUserProfileUserUpsert {
  final String id;
  UpsertUserProfileUserUpsert.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpsertUserProfileUserUpsert otherTyped = other as UpsertUserProfileUserUpsert;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  UpsertUserProfileUserUpsert({
    required this.id,
  });
}

@immutable
class UpsertUserProfileData {
  final UpsertUserProfileUserUpsert user_upsert;
  UpsertUserProfileData.fromJson(dynamic json):
  
  user_upsert = UpsertUserProfileUserUpsert.fromJson(json['user_upsert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpsertUserProfileData otherTyped = other as UpsertUserProfileData;
    return user_upsert == otherTyped.user_upsert;
    
  }
  @override
  int get hashCode => user_upsert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['user_upsert'] = user_upsert.toJson();
    return json;
  }

  UpsertUserProfileData({
    required this.user_upsert,
  });
}

@immutable
class UpsertUserProfileVariables {
  final String username;
  final String email;
  final String passwordHash;
  final String role;
  late final Optional<String>displayName;
  late final Optional<String>profilePictureUrl;
  late final Optional<String>bio;
  late final Optional<String>preferredLanguage;
  late final Optional<String>location;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  UpsertUserProfileVariables.fromJson(Map<String, dynamic> json):
  
  username = nativeFromJson<String>(json['username']),
  email = nativeFromJson<String>(json['email']),
  passwordHash = nativeFromJson<String>(json['passwordHash']),
  role = nativeFromJson<String>(json['role']) {
  
  
  
  
  
  
    displayName = Optional.optional(nativeFromJson, nativeToJson);
    displayName.value = json['displayName'] == null ? null : nativeFromJson<String>(json['displayName']);
  
  
    profilePictureUrl = Optional.optional(nativeFromJson, nativeToJson);
    profilePictureUrl.value = json['profilePictureUrl'] == null ? null : nativeFromJson<String>(json['profilePictureUrl']);
  
  
    bio = Optional.optional(nativeFromJson, nativeToJson);
    bio.value = json['bio'] == null ? null : nativeFromJson<String>(json['bio']);
  
  
    preferredLanguage = Optional.optional(nativeFromJson, nativeToJson);
    preferredLanguage.value = json['preferredLanguage'] == null ? null : nativeFromJson<String>(json['preferredLanguage']);
  
  
    location = Optional.optional(nativeFromJson, nativeToJson);
    location.value = json['location'] == null ? null : nativeFromJson<String>(json['location']);
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final UpsertUserProfileVariables otherTyped = other as UpsertUserProfileVariables;
    return username == otherTyped.username && 
    email == otherTyped.email && 
    passwordHash == otherTyped.passwordHash && 
    role == otherTyped.role && 
    displayName == otherTyped.displayName && 
    profilePictureUrl == otherTyped.profilePictureUrl && 
    bio == otherTyped.bio && 
    preferredLanguage == otherTyped.preferredLanguage && 
    location == otherTyped.location;
    
  }
  @override
  int get hashCode => Object.hashAll([username.hashCode, email.hashCode, passwordHash.hashCode, role.hashCode, displayName.hashCode, profilePictureUrl.hashCode, bio.hashCode, preferredLanguage.hashCode, location.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['username'] = nativeToJson<String>(username);
    json['email'] = nativeToJson<String>(email);
    json['passwordHash'] = nativeToJson<String>(passwordHash);
    json['role'] = nativeToJson<String>(role);
    if(displayName.state == OptionalState.set) {
      json['displayName'] = displayName.toJson();
    }
    if(profilePictureUrl.state == OptionalState.set) {
      json['profilePictureUrl'] = profilePictureUrl.toJson();
    }
    if(bio.state == OptionalState.set) {
      json['bio'] = bio.toJson();
    }
    if(preferredLanguage.state == OptionalState.set) {
      json['preferredLanguage'] = preferredLanguage.toJson();
    }
    if(location.state == OptionalState.set) {
      json['location'] = location.toJson();
    }
    return json;
  }

  UpsertUserProfileVariables({
    required this.username,
    required this.email,
    required this.passwordHash,
    required this.role,
    required this.displayName,
    required this.profilePictureUrl,
    required this.bio,
    required this.preferredLanguage,
    required this.location,
  });
}

