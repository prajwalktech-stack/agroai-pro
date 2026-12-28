library dataconnect_generated;
import 'package:firebase_data_connect/firebase_data_connect.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';

part 'upsert_user_profile.dart';

part 'create_crop.dart';

part 'record_farm_activity.dart';

part 'save_disease_detection.dart';

part 'create_market_listing.dart';

part 'create_forum_post.dart';

part 'get_my_profile.dart';

part 'list_crops.dart';

part 'list_my_farm_activities.dart';

part 'list_my_disease_detections.dart';

part 'list_marketplace.dart';

part 'list_forum_posts.dart';







class ExampleConnector {
  
  
  UpsertUserProfileVariablesBuilder upsertUserProfile ({required String username, required String email, required String passwordHash, required String role, }) {
    return UpsertUserProfileVariablesBuilder(dataConnect, username: username,email: email,passwordHash: passwordHash,role: role,);
  }
  
  
  CreateCropVariablesBuilder createCrop ({required String name, required String type, }) {
    return CreateCropVariablesBuilder(dataConnect, name: name,type: type,);
  }
  
  
  RecordFarmActivityVariablesBuilder recordFarmActivity ({required String activityType, required DateTime activityDate, }) {
    return RecordFarmActivityVariablesBuilder(dataConnect, activityType: activityType,activityDate: activityDate,);
  }
  
  
  SaveDiseaseDetectionVariablesBuilder saveDiseaseDetection ({required String imageUrl, required String detectedDisease, required double confidenceScore, required DateTime detectionDate, required String cropId, }) {
    return SaveDiseaseDetectionVariablesBuilder(dataConnect, imageUrl: imageUrl,detectedDisease: detectedDisease,confidenceScore: confidenceScore,detectionDate: detectionDate,cropId: cropId,);
  }
  
  
  CreateMarketListingVariablesBuilder createMarketListing ({required String title, required String description, required String category, required double price, required String currency, required String status, }) {
    return CreateMarketListingVariablesBuilder(dataConnect, title: title,description: description,category: category,price: price,currency: currency,status: status,);
  }
  
  
  CreateForumPostVariablesBuilder createForumPost ({required String title, required String content, }) {
    return CreateForumPostVariablesBuilder(dataConnect, title: title,content: content,);
  }
  
  
  GetMyProfileVariablesBuilder getMyProfile () {
    return GetMyProfileVariablesBuilder(dataConnect, );
  }
  
  
  ListCropsVariablesBuilder listCrops () {
    return ListCropsVariablesBuilder(dataConnect, );
  }
  
  
  ListMyFarmActivitiesVariablesBuilder listMyFarmActivities () {
    return ListMyFarmActivitiesVariablesBuilder(dataConnect, );
  }
  
  
  ListMyDiseaseDetectionsVariablesBuilder listMyDiseaseDetections () {
    return ListMyDiseaseDetectionsVariablesBuilder(dataConnect, );
  }
  
  
  ListMarketplaceVariablesBuilder listMarketplace () {
    return ListMarketplaceVariablesBuilder(dataConnect, );
  }
  
  
  ListForumPostsVariablesBuilder listForumPosts () {
    return ListForumPostsVariablesBuilder(dataConnect, );
  }
  

  static ConnectorConfig connectorConfig = ConnectorConfig(
    'asia-south1',
    'example',
    'agroai-pro8-service',
  );

  ExampleConnector({required this.dataConnect});
  static ExampleConnector get instance {
    
    return ExampleConnector(
        dataConnect: FirebaseDataConnect.instanceFor(
            connectorConfig: connectorConfig,
            
            sdkType: CallerSDKType.generated));
  }

  FirebaseDataConnect dataConnect;
}
