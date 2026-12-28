part of 'generated.dart';

class GetMyProfileVariablesBuilder {
  
  final FirebaseDataConnect _dataConnect;
  GetMyProfileVariablesBuilder(this._dataConnect, );
  Deserializer<GetMyProfileData> dataDeserializer = (dynamic json)  => GetMyProfileData.fromJson(jsonDecode(json));
  
  Future<QueryResult<GetMyProfileData, void>> execute() {
    return ref().execute();
  }

  QueryRef<GetMyProfileData, void> ref() {
    
    return _dataConnect.query("GetMyProfile", dataDeserializer, emptySerializer, null);
  }
}

@immutable
class GetMyProfileUsers {
  final String id;
  final String username;
  final String email;
  final String? displayName;
  final String role;
  final String? profilePictureUrl;
  final String? bio;
  final String? preferredLanguage;
  final String? location;
  final Timestamp createdAt;
  GetMyProfileUsers.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']),
  username = nativeFromJson<String>(json['username']),
  email = nativeFromJson<String>(json['email']),
  displayName = json['displayName'] == null ? null : nativeFromJson<String>(json['displayName']),
  role = nativeFromJson<String>(json['role']),
  profilePictureUrl = json['profilePictureUrl'] == null ? null : nativeFromJson<String>(json['profilePictureUrl']),
  bio = json['bio'] == null ? null : nativeFromJson<String>(json['bio']),
  preferredLanguage = json['preferredLanguage'] == null ? null : nativeFromJson<String>(json['preferredLanguage']),
  location = json['location'] == null ? null : nativeFromJson<String>(json['location']),
  createdAt = Timestamp.fromJson(json['createdAt']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetMyProfileUsers otherTyped = other as GetMyProfileUsers;
    return id == otherTyped.id && 
    username == otherTyped.username && 
    email == otherTyped.email && 
    displayName == otherTyped.displayName && 
    role == otherTyped.role && 
    profilePictureUrl == otherTyped.profilePictureUrl && 
    bio == otherTyped.bio && 
    preferredLanguage == otherTyped.preferredLanguage && 
    location == otherTyped.location && 
    createdAt == otherTyped.createdAt;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, username.hashCode, email.hashCode, displayName.hashCode, role.hashCode, profilePictureUrl.hashCode, bio.hashCode, preferredLanguage.hashCode, location.hashCode, createdAt.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    json['username'] = nativeToJson<String>(username);
    json['email'] = nativeToJson<String>(email);
    if (displayName != null) {
      json['displayName'] = nativeToJson<String?>(displayName);
    }
    json['role'] = nativeToJson<String>(role);
    if (profilePictureUrl != null) {
      json['profilePictureUrl'] = nativeToJson<String?>(profilePictureUrl);
    }
    if (bio != null) {
      json['bio'] = nativeToJson<String?>(bio);
    }
    if (preferredLanguage != null) {
      json['preferredLanguage'] = nativeToJson<String?>(preferredLanguage);
    }
    if (location != null) {
      json['location'] = nativeToJson<String?>(location);
    }
    json['createdAt'] = createdAt.toJson();
    return json;
  }

  GetMyProfileUsers({
    required this.id,
    required this.username,
    required this.email,
    this.displayName,
    required this.role,
    this.profilePictureUrl,
    this.bio,
    this.preferredLanguage,
    this.location,
    required this.createdAt,
  });
}

@immutable
class GetMyProfileData {
  final List<GetMyProfileUsers> users;
  GetMyProfileData.fromJson(dynamic json):
  
  users = (json['users'] as List<dynamic>)
        .map((e) => GetMyProfileUsers.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final GetMyProfileData otherTyped = other as GetMyProfileData;
    return users == otherTyped.users;
    
  }
  @override
  int get hashCode => users.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['users'] = users.map((e) => e.toJson()).toList();
    return json;
  }

  GetMyProfileData({
    required this.users,
  });
}

