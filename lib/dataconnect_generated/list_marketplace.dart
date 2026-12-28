part of 'generated.dart';

class ListMarketplaceVariablesBuilder {
  Optional<String> _category = Optional.optional(nativeFromJson, nativeToJson);
  Optional<int> _limit = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;
  ListMarketplaceVariablesBuilder category(String? t) {
   _category.value = t;
   return this;
  }
  ListMarketplaceVariablesBuilder limit(int? t) {
   _limit.value = t;
   return this;
  }

  ListMarketplaceVariablesBuilder(this._dataConnect, );
  Deserializer<ListMarketplaceData> dataDeserializer = (dynamic json)  => ListMarketplaceData.fromJson(jsonDecode(json));
  Serializer<ListMarketplaceVariables> varsSerializer = (ListMarketplaceVariables vars) => jsonEncode(vars.toJson());
  Future<QueryResult<ListMarketplaceData, ListMarketplaceVariables>> execute() {
    return ref().execute();
  }

  QueryRef<ListMarketplaceData, ListMarketplaceVariables> ref() {
    ListMarketplaceVariables vars= ListMarketplaceVariables(category: _category,limit: _limit,);
    return _dataConnect.query("ListMarketplace", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class ListMarketplaceMarketListings {
  final String id;
  final String title;
  final String description;
  final String category;
  final double price;
  final String currency;
  final List<String>? imageUrls;
  final String? location;
  final Timestamp listedDate;
  final ListMarketplaceMarketListingsUser user;
  ListMarketplaceMarketListings.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']),
  title = nativeFromJson<String>(json['title']),
  description = nativeFromJson<String>(json['description']),
  category = nativeFromJson<String>(json['category']),
  price = nativeFromJson<double>(json['price']),
  currency = nativeFromJson<String>(json['currency']),
  imageUrls = json['imageUrls'] == null ? null : (json['imageUrls'] as List<dynamic>)
        .map((e) => nativeFromJson<String>(e))
        .toList(),
  location = json['location'] == null ? null : nativeFromJson<String>(json['location']),
  listedDate = Timestamp.fromJson(json['listedDate']),
  user = ListMarketplaceMarketListingsUser.fromJson(json['user']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMarketplaceMarketListings otherTyped = other as ListMarketplaceMarketListings;
    return id == otherTyped.id && 
    title == otherTyped.title && 
    description == otherTyped.description && 
    category == otherTyped.category && 
    price == otherTyped.price && 
    currency == otherTyped.currency && 
    imageUrls == otherTyped.imageUrls && 
    location == otherTyped.location && 
    listedDate == otherTyped.listedDate && 
    user == otherTyped.user;
    
  }
  @override
  int get hashCode => Object.hashAll([id.hashCode, title.hashCode, description.hashCode, category.hashCode, price.hashCode, currency.hashCode, imageUrls.hashCode, location.hashCode, listedDate.hashCode, user.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    json['title'] = nativeToJson<String>(title);
    json['description'] = nativeToJson<String>(description);
    json['category'] = nativeToJson<String>(category);
    json['price'] = nativeToJson<double>(price);
    json['currency'] = nativeToJson<String>(currency);
    if (imageUrls != null) {
      json['imageUrls'] = imageUrls?.map((e) => nativeToJson<String>(e)).toList();
    }
    if (location != null) {
      json['location'] = nativeToJson<String?>(location);
    }
    json['listedDate'] = listedDate.toJson();
    json['user'] = user.toJson();
    return json;
  }

  ListMarketplaceMarketListings({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.currency,
    this.imageUrls,
    this.location,
    required this.listedDate,
    required this.user,
  });
}

@immutable
class ListMarketplaceMarketListingsUser {
  final String? displayName;
  final String username;
  ListMarketplaceMarketListingsUser.fromJson(dynamic json):
  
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

    final ListMarketplaceMarketListingsUser otherTyped = other as ListMarketplaceMarketListingsUser;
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

  ListMarketplaceMarketListingsUser({
    this.displayName,
    required this.username,
  });
}

@immutable
class ListMarketplaceData {
  final List<ListMarketplaceMarketListings> marketListings;
  ListMarketplaceData.fromJson(dynamic json):
  
  marketListings = (json['marketListings'] as List<dynamic>)
        .map((e) => ListMarketplaceMarketListings.fromJson(e))
        .toList();
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final ListMarketplaceData otherTyped = other as ListMarketplaceData;
    return marketListings == otherTyped.marketListings;
    
  }
  @override
  int get hashCode => marketListings.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['marketListings'] = marketListings.map((e) => e.toJson()).toList();
    return json;
  }

  ListMarketplaceData({
    required this.marketListings,
  });
}

@immutable
class ListMarketplaceVariables {
  late final Optional<String>category;
  late final Optional<int>limit;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  ListMarketplaceVariables.fromJson(Map<String, dynamic> json) {
  
  
    category = Optional.optional(nativeFromJson, nativeToJson);
    category.value = json['category'] == null ? null : nativeFromJson<String>(json['category']);
  
  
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

    final ListMarketplaceVariables otherTyped = other as ListMarketplaceVariables;
    return category == otherTyped.category && 
    limit == otherTyped.limit;
    
  }
  @override
  int get hashCode => Object.hashAll([category.hashCode, limit.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    if(category.state == OptionalState.set) {
      json['category'] = category.toJson();
    }
    if(limit.state == OptionalState.set) {
      json['limit'] = limit.toJson();
    }
    return json;
  }

  ListMarketplaceVariables({
    required this.category,
    required this.limit,
  });
}

