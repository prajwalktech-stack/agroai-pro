part of 'generated.dart';

class CreateMarketListingVariablesBuilder {
  String title;
  String description;
  String category;
  double price;
  String currency;
  String status;
  Optional<List<String>> _imageUrls = Optional.optional(listDeserializer(nativeFromJson), listSerializer(nativeToJson));
  Optional<String> _location = Optional.optional(nativeFromJson, nativeToJson);
  Optional<String> _contactInfo = Optional.optional(nativeFromJson, nativeToJson);

  final FirebaseDataConnect _dataConnect;  CreateMarketListingVariablesBuilder imageUrls(List<String>? t) {
   _imageUrls.value = t;
   return this;
  }
  CreateMarketListingVariablesBuilder location(String? t) {
   _location.value = t;
   return this;
  }
  CreateMarketListingVariablesBuilder contactInfo(String? t) {
   _contactInfo.value = t;
   return this;
  }

  CreateMarketListingVariablesBuilder(this._dataConnect, {required  this.title,required  this.description,required  this.category,required  this.price,required  this.currency,required  this.status,});
  Deserializer<CreateMarketListingData> dataDeserializer = (dynamic json)  => CreateMarketListingData.fromJson(jsonDecode(json));
  Serializer<CreateMarketListingVariables> varsSerializer = (CreateMarketListingVariables vars) => jsonEncode(vars.toJson());
  Future<OperationResult<CreateMarketListingData, CreateMarketListingVariables>> execute() {
    return ref().execute();
  }

  MutationRef<CreateMarketListingData, CreateMarketListingVariables> ref() {
    CreateMarketListingVariables vars= CreateMarketListingVariables(title: title,description: description,category: category,price: price,currency: currency,status: status,imageUrls: _imageUrls,location: _location,contactInfo: _contactInfo,);
    return _dataConnect.mutation("CreateMarketListing", dataDeserializer, varsSerializer, vars);
  }
}

@immutable
class CreateMarketListingMarketListingInsert {
  final String id;
  CreateMarketListingMarketListingInsert.fromJson(dynamic json):
  
  id = nativeFromJson<String>(json['id']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateMarketListingMarketListingInsert otherTyped = other as CreateMarketListingMarketListingInsert;
    return id == otherTyped.id;
    
  }
  @override
  int get hashCode => id.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['id'] = nativeToJson<String>(id);
    return json;
  }

  CreateMarketListingMarketListingInsert({
    required this.id,
  });
}

@immutable
class CreateMarketListingData {
  final CreateMarketListingMarketListingInsert marketListing_insert;
  CreateMarketListingData.fromJson(dynamic json):
  
  marketListing_insert = CreateMarketListingMarketListingInsert.fromJson(json['marketListing_insert']);
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateMarketListingData otherTyped = other as CreateMarketListingData;
    return marketListing_insert == otherTyped.marketListing_insert;
    
  }
  @override
  int get hashCode => marketListing_insert.hashCode;
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['marketListing_insert'] = marketListing_insert.toJson();
    return json;
  }

  CreateMarketListingData({
    required this.marketListing_insert,
  });
}

@immutable
class CreateMarketListingVariables {
  final String title;
  final String description;
  final String category;
  final double price;
  final String currency;
  final String status;
  late final Optional<List<String>>imageUrls;
  late final Optional<String>location;
  late final Optional<String>contactInfo;
  @Deprecated('fromJson is deprecated for Variable classes as they are no longer required for deserialization.')
  CreateMarketListingVariables.fromJson(Map<String, dynamic> json):
  
  title = nativeFromJson<String>(json['title']),
  description = nativeFromJson<String>(json['description']),
  category = nativeFromJson<String>(json['category']),
  price = nativeFromJson<double>(json['price']),
  currency = nativeFromJson<String>(json['currency']),
  status = nativeFromJson<String>(json['status']) {
  
  
  
  
  
  
  
  
    imageUrls = Optional.optional(listDeserializer(nativeFromJson), listSerializer(nativeToJson));
    imageUrls.value = json['imageUrls'] == null ? null : (json['imageUrls'] as List<dynamic>)
        .map((e) => nativeFromJson<String>(e))
        .toList();
  
  
    location = Optional.optional(nativeFromJson, nativeToJson);
    location.value = json['location'] == null ? null : nativeFromJson<String>(json['location']);
  
  
    contactInfo = Optional.optional(nativeFromJson, nativeToJson);
    contactInfo.value = json['contactInfo'] == null ? null : nativeFromJson<String>(json['contactInfo']);
  
  }
  @override
  bool operator ==(Object other) {
    if(identical(this, other)) {
      return true;
    }
    if(other.runtimeType != runtimeType) {
      return false;
    }

    final CreateMarketListingVariables otherTyped = other as CreateMarketListingVariables;
    return title == otherTyped.title && 
    description == otherTyped.description && 
    category == otherTyped.category && 
    price == otherTyped.price && 
    currency == otherTyped.currency && 
    status == otherTyped.status && 
    imageUrls == otherTyped.imageUrls && 
    location == otherTyped.location && 
    contactInfo == otherTyped.contactInfo;
    
  }
  @override
  int get hashCode => Object.hashAll([title.hashCode, description.hashCode, category.hashCode, price.hashCode, currency.hashCode, status.hashCode, imageUrls.hashCode, location.hashCode, contactInfo.hashCode]);
  

  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = {};
    json['title'] = nativeToJson<String>(title);
    json['description'] = nativeToJson<String>(description);
    json['category'] = nativeToJson<String>(category);
    json['price'] = nativeToJson<double>(price);
    json['currency'] = nativeToJson<String>(currency);
    json['status'] = nativeToJson<String>(status);
    if(imageUrls.state == OptionalState.set) {
      json['imageUrls'] = imageUrls.toJson();
    }
    if(location.state == OptionalState.set) {
      json['location'] = location.toJson();
    }
    if(contactInfo.state == OptionalState.set) {
      json['contactInfo'] = contactInfo.toJson();
    }
    return json;
  }

  CreateMarketListingVariables({
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.currency,
    required this.status,
    required this.imageUrls,
    required this.location,
    required this.contactInfo,
  });
}

