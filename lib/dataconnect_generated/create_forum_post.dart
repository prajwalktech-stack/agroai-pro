part of 'generated.dart';

class CreateForumPostVariablesBuilder {
  String title;
  String content;
  Optional<String> _parentPostId = Optional.optional(nativeFromJson, nativeToJson);
  Optional<List<String>> _tags = Optional.optional(listDeserializer(nativeFromJson), listSerializer(nativeToJson));

  final FirebaseDataConnect _dataConnect;  CreateForumPostVariablesBuilder parentPostId(String? t) {
   _parentPostId.value = t;
   return this;
  }
  CreateForumPostVariablesBuilder tags(List<String>? t) {
   _tags.value = t;
   return this;
  }

  CreateForumPostVariablesBuilder(this._dataConnect, {required  this.title,required  this.content,});
  Deserializer<CreateForumPostData> dataDeserializer = (dynamic json)  => CreateForumPostData.fromJson(jsonDecode(json));
  Serializer<CreateForumPostVariables> varsSerializer = (CreateForumPostVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<CreateForumPostData, CreateForumPostVariables>> execute() {
    return ref().execute();
  }

  MutationRef<CreateForumPostData, CreateForumPostVariables> ref() {
    CreateForumPostVariables vars= CreateForumPostVariables(title: title,content: content,parentPostId: _parentPostId,tags: _tags,);
    return _dataConnect.mutation("CreateForumPost", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class CreateForumPostForumPostInsert {
  final String id;
  CreateForumPostForumPostInsert.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateForumPostForumPostInsert otherTyped = other as CreateForumPostForumPostInsert;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  CreateForumPostForumPostInsert({
    required this.id,
  });
}

@immutable
class CreateForumPostData {
  final CreateForumPostForumPostInsert forumPost_insert;
  CreateForumPostData.fromJson(dynamic json):
  
  forumPost_insert = CreateForumPostForumPostInsert.fromJson(json['forumPost_insert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateForumPostData otherTyped = other as CreateForumPostData;
    return forumPost_insert == otherTyped.forumPost_insert;
    
  }
  @override
  int get hashCode => forumPost_insert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['forumPost_insert'] = forumPost_insert.toJson();
    return json;
  }

  CreateForumPostData({
    required this.forumPost_insert,
  });
}

@immutable
class CreateForumPostVariables {
  final String title;
  final String content;
  late final Optional<String>parentPostId;
  late final Optional<List<String>>tags;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  CreateForumPostVariables.fromJson(Map<String, dynamic> json):
  
  title = nativeFromJson<String>(json['title']),
  content = nativeFromJson<String>(json['content']) {
  
  
  
  
    parentPostId = Optional.optional(nativeFromJson, nativeToJson);
    parentPostId.value = json['parentPostId'] == null ? null : nativeFromJson<String>(json['parentPostId']);
  
  
    tags = Optional.optional(listDeserializer(nativeFromJson), listSerializer(nativeToJson));
    tags.value = json['tags'] == null ? null : (json['tags'] as List<dynamic>)
        .map((e) => nativeFromJson<String>(e))
        .toList();
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateForumPostVariables otherTyped = other as CreateForumPostVariables;
    return title == otherTyped.title && 
    content == otherTyped.content && 
    parentPostId == otherTyped.parentPostId && 
    tags == otherTyped.tags;
    
  }
  @override
  int get hashCode => Object.hashAll([title.hashCode, content.hashCode, parentPostId.hashCode, tags.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['title'] = nativeToJson<String>(title);
    json['content'] = nativeToJson<String>(content);
    if(parentPostId.state == OptionalState.set) {
      json['parentPostId'] = parentPostId.toJson();
    }
    if(tags.state == OptionalState.set) {
      json['tags'] = tags.toJson();
    }
    return json;
  }

  CreateForumPostVariables({
    required this.title,
    required this.content,
    required this.parentPostId,
    required this.tags,
  });
}

