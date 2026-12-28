part of 'generated.dart';

class ListForumPostsVariablesBuilder {
  Optional<int> _limit = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;
  ListForumPostsVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ListForumPostsVariablesBuilder(this._dataConnect, );
  Deserializer<ListForumPostsData> dataDeserializer = (dynamic json)  => ListForumPostsData.fromJson(jsonDecode(json));
  Serializer<ListForumPostsVariables> varsSerializer = (ListForumPostsVariables vars) => jsonEncode(vars.toJson());
  Future<QueryResult<ListForumPostsData, ListForumPostsVariables>> execute() {
    return ref().execute();
  }

  QueryRef<ListForumPostsData, ListForumPostsVariables> ref() {
    ListForumPostsVariables vars= ListForumPostsVariables(limit: _limit,);
    return _dataConnect.query("ListForumPosts", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class ListForumPostsForumPosts {
  final String id;
  final String title;
  final String content;
  final Timestamp postDate;
  final List<String>? tags;
  final ListForumPostsForumPostsUser user;
  ListForumPostsForumPosts.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']),
  title = nativeFromJson<String>(json['title']),
  content = nativeFromJson<String>(json['content']),
  postDate = Timestamp.fromJson(json['postDate']),
  tags = json['tags'] == null ? null : (json['tags'] as List<dynamic>)
        .map((e) => nativeFromJson<String>(e))
        .toList(),
  user = ListForumPostsForumPostsUser.fromJson(json['user']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListForumPostsForumPosts otherTyped = other as ListForumPostsForumPosts;
    return id == otherTyped.id && 
    title == otherTyped.title && 
    content == otherTyped.content && 
    postDate == otherTyped.postDate && 
    tags == otherTyped.tags && 
    user == otherTyped.user;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, title.hashCode, content.hashCode, postDate.hashCode, tags.hashCode, user.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    json['title'] = nativeToJson<String>(title);
    json['content'] = nativeToJson<String>(content);
    json['postDate'] = postDate.toJson();
    if (tags != null) {
      json['tags'] = tags?.map((e) => nativeToJson<String>(e)).toList();
    }
    json['user'] = user.toJson();
    return json;
  }

  ListForumPostsForumPosts({
    required this.id,
    required this.title,
    required this.content,
    required this.postDate,
    this.tags,
    required this.user,
  });
}

@immutable
class ListForumPostsForumPostsUser {
  final String? displayName;
  final String username;
  ListForumPostsForumPostsUser.fromJson(dynamic json):
  
  displayName = json['displayName'] == null ? null : nativeFromJson<String>(json['displayName']),
  username = nativeFromJson<String>(json['username']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListForumPostsForumPostsUser otherTyped = other as ListForumPostsForumPostsUser;
    return displayName == otherTyped.displayName && 
    username == otherTyped.username;
    
  }
  @override
  int get hashCode => Object.hashAll([displayName.hashCode, username.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    if (displayName != null) {
      json['displayName'] = nativeToJson<String?>(displayName);
    }
    json['username'] = nativeToJson<String>(username);
    return json;
  }

  ListForumPostsForumPostsUser({
    this.displayName,
    required this.username,
  });
}

@immutable
class ListForumPostsData {
  final List<ListForumPostsForumPosts> forumPosts;
  ListForumPostsData.fromJson(dynamic json):
  
  forumPosts = (json['forumPosts'] as List<dynamic>)
        .map((e) => ListForumPostsForumPosts.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListForumPostsData otherTyped = other as ListForumPostsData;
    return forumPosts == otherTyped.forumPosts;
    
  }
  @override
  int get hashCode => forumPosts.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['forumPosts'] = forumPosts.map((e) => e.toJson()).toList();
    return json;
  }

  ListForumPostsData({
    required this.forumPosts,
  });
}

@immutable
class ListForumPostsVariables {
  late final Optional<int>limit;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  ListForumPostsVariables.fromJson(Map<String, dynamic> json) {
  
  
    limit = Optional.optional(nativeFromJson, nativeToJson);
    limit.value = json['limit'] == null ? null : nativeFromJson<int>(json['limit']);
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListForumPostsVariables otherTyped = other as ListForumPostsVariables;
    return limit == otherTyped.limit;
    
  }
  @override
  int get hashCode => limit.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    if(limit.state == OptionalState.set) {
      json['limit'] = limit.toJson();
    }
    return json;
  }

  ListForumPostsVariables({
    required this.limit,
  });
}

