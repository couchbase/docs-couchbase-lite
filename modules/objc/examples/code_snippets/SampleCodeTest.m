//
//  SampleCodeTest.m
//  CouchbaseLite
//
//  Copyright (c) 2018 Couchbase, Inc All rights reserved.
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

#import <UIKit/UIKit.h>
#import <CouchbaseLite/CouchbaseLite.h>
#import <CoreML/CoreML.h>
#import <ifaddrs.h>
#import <net/if.h>


#pragma mark - !!!Note
/**
 Note for Consistency across the code snippets:

 1. We will keep the '*' with instance after the space.
    `NSDictionary *dict = [NSDictionary dictionary];`

 2. For making more space in single line, we will avoid space after the ':' in function call.
    `[myMLModel predictImage:imageData];`

 3. Will only keep `self.database` when using database, query and replicator related code snippet.
    Except when creating a new database sample.

 4. Will only keep `self.otherDB` when using listener-db

 5. While using replicator/listener, we will use as ivar `self.replicator` and `self.listener` resp.
 */

#pragma mark -

// tag::predictive-model[]
// `myMLModel` is a fake implementation
// this would be the implementation of the ml model you have chosen
@interface myMLModel :NSObject

+ (NSDictionary*)predictImage:(NSData*)data;

@end

@interface ImageClassifierModel :NSObject <CBLPredictiveModel>

- (nullable CBLDictionary*) predict:(CBLDictionary*)input;

@end

@implementation ImageClassifierModel

- (nullable CBLDictionary*) predict:(CBLDictionary*)input; {
    CBLBlob *blob = [input blobForKey:@"photo"];
    if (!blob) {
        return nil;
    }

    NSData *imageData = blob.content;
    // `myMLModel` is a fake implementation
    // this would be the implementation of the ml model you have chosen
    NSDictionary *modelOutput = [myMLModel predictImage:imageData];

    CBLMutableDictionary *output = [[CBLMutableDictionary alloc] initWithData:modelOutput];
    return output; // <1>
}

@end
// end::predictive-model[]

// to avoid link error
@implementation myMLModel
+ (NSDictionary*)predictImage:(NSData*)data { return [NSDictionary dictionary]; }
@end

// tag::custom-logging[]
@interface LogTestLogger :NSObject<CBLLogger>

// set the log level
@property (nonatomic) CBLLogLevel level;

@end

#pragma mark - Custom Logger class

@implementation LogTestLogger

@synthesize level=_level;

- (void) logWithLevel:(CBLLogLevel)level domain:(CBLLogDomain)domain message:(NSString*)message {
    // handle the message, for example piping it to
    // a third party framework
}

@end

// end::custom-logging[]

// tag::new-custom-logging[]
@interface TestLogSink :NSObject<CBLLogSinkProtocol>

@end

@implementation TestLogSink

- (void) writeLogWithLevel:(CBLLogLevel)level domain:(CBLLogDomain)domain message:(NSString*)message {
    // handle the message, for example piping it to
    // a third party framework
}

@end
// end::new-custom-logging[]

// tag::local-win-conflict-resolver[]
@interface LocalWinConflictResolver :NSObject<CBLConflictResolver>
@end

@implementation LocalWinConflictResolver
- (CBLDocument*) resolve:(CBLConflict*)conflict {
    return conflict.localDocument;
}

@end
// end::local-win-conflict-resolver[]

// tag::remote-win-conflict-resolver[]
@interface RemoteWinConflictResolver:NSObject<CBLConflictResolver>
@end

@implementation RemoteWinConflictResolver
- (CBLDocument*) resolve:(CBLConflict*)conflict {
    return conflict.remoteDocument;
}

@end
// end::remote-win-conflict-resolver[]


// tag::merge-conflict-resolver[]
@interface MergeConflictResolver:NSObject<CBLConflictResolver>
@end

@implementation MergeConflictResolver
- (CBLDocument*) resolve:(CBLConflict*)conflict {
    NSDictionary *localDict = conflict.localDocument.toDictionary;
    NSDictionary *remoteDict = conflict.remoteDocument.toDictionary;

    NSMutableDictionary *result = [NSMutableDictionary dictionaryWithDictionary:localDict];
    [result addEntriesFromDictionary:remoteDict];

    return [[CBLMutableDocument alloc] initWithID:conflict.documentID
                                             data:result];
}

@end
// end::merge-conflict-resolver[]

@interface Hotel :NSObject
@property (nonatomic) NSString *id;
@property (nonatomic) NSString *name;
@property (nonatomic) NSString *city;
@property (nonatomic) NSString *country;
@property (nonatomic) NSString *descriptive;
@end

@implementation Hotel
@synthesize id, name, city, country, descriptive;
@end

@interface SampleCodeTest :NSObject
@property(nonatomic) CBLDatabase *database;
@property(nonatomic) CBLCollection *collection;
@property(nonatomic) CBLDatabase *otherDB;
@property(nonatomic) CBLURLEndpointListener *listener;
@property(nonatomic) CBLReplicator *replicator;
@end

@implementation SampleCodeTest

#pragma mark - Database

- (void) dontTestNewDatabase {
    // tag::new-database[]
    NSError *error;
    CBLDatabase *database = [[CBLDatabase alloc] initWithName:@"my-database" error:&error];
    if (!database) {
        NSLog(@"Cannot open the database:%@", error);
    }
    self.database = database;
    // end::new-database[]

    // tag::close-database[]
    if (![self.database close:&error])
        NSLog(@"Error closing db:%@", error);

    // end::close-database[]
}

- (void) dontTestDatabaseFullSync {
  CBLDatabaseConfiguration* config = [[CBLDatabaseConfiguration alloc] init];
  // tag::database-fullsync[]
  config.fullSync = true;
  // end::database-fullsync[]
}

#if COUCHBASE_ENTERPRISE
- (void) dontTestDatabaseEncryption {
    // tag::database-encryption[]
    CBLDatabaseConfiguration *config = [[CBLDatabaseConfiguration alloc] init];
    config.encryptionKey = [[CBLEncryptionKey alloc] initWithPassword:@"secretpassword"];
    NSError *error;
    self.database = [[CBLDatabase alloc] initWithName:@"my-database" config:config error:&error];
    if (!self.database) {
        NSLog(@"Cannot open the database:%@", error);
    }
    // end::database-encryption[]
}
#endif

#pragma mark - Logging

- (void) dontTestOldLoggingApi {
    // tag::console-logging[]
    CBLDatabase.log.console.domains = kCBLLogDomainAll; // <.>
    CBLDatabase.log.console.level = kCBLLogLevelVerbose; // <.>
    // end::console-logging[]
    
    // tag::file-logging[]
    NSString *tempFolder = [NSTemporaryDirectory() stringByAppendingPathComponent: @"cbllog"];
    CBLLogFileConfiguration *config = [[CBLLogFileConfiguration alloc] initWithDirectory:tempFolder]; // <.>
    config.maxRotateCount = 12; // <.>
    config.maxSize = 524288; // <.>
    config.usePlainText = NO; // <.>
    [CBLDatabase.log.file setConfig:config];
    [CBLDatabase.log.file setLevel:kCBLLogLevelVerbose]; // <.>
    // end::file-logging[]
    
    // tag::set-custom-logging[]
    LogTestLogger *logger = [[LogTestLogger alloc] init];
    logger.level = kCBLLogLevelWarning;
    [CBLDatabase.log setCustom:logger];
    // end::set-custom-logging[]
}

- (void) dontTestNewLoggingApi {
    // tag::new-console-logging[]
    CBLLogSinks.console = [[CBLConsoleLogSink alloc] initWithLevel:kCBLLogLevelVerbose domains:kCBLLogDomainAll];
    // end::new-console-logging[]
    
    // tag::new-file-logging[]
    NSString* tempFolder = [NSTemporaryDirectory() stringByAppendingPathComponent:  @"cbllog"];
    CBLLogSinks.file = [[CBLFileLogSink alloc] initWithLevel:kCBLLogLevelVerbose
                                                   directory:tempFolder
                                                usePlaintext:false
                                                maxKeptFiles:12
                                                 maxFileSize:524288];
    // end::new-file-logging[]
    
    // tag::set-new-custom-logging[]
    TestLogSink* sink = [[TestLogSink alloc] init];
    CBLLogSinks.custom = [[CBLCustomLogSink alloc] initWithLevel:kCBLLogLevelWarning logSink:sink];
    // end::set-new-custom-logging[]
}

- (void) dontTestLoadingPrebuilt {
    // tag::prebuilt-database[]
    // Note:Getting the path to a database is platform-specific.
    // For iOS you need to get the path from the main bundle.
    if (![CBLDatabase databaseExists:@"travel-sample" inDirectory:nil]) {
        NSError *error;
        NSString *path = [[NSBundle bundleForClass:[self class]] pathForResource:@"travel-sample" ofType:@"cblite2"];
        if (![CBLDatabase copyFromPath:path toDatabase:@"travel-sample" withConfig:nil error:&error]) {
            [NSException raise:NSInternalInconsistencyException
                        format:@"Could not load pre-built database:%@", error];
        }
    }
    // end::prebuilt-database[]
}

#pragma mark - Document

- (void) dontTestInitializer {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:&error];

    // tag::initializer[]
    CBLMutableDocument *doc = [[CBLMutableDocument alloc] init];
    [doc setString:@"task" forKey:@"task"];
    [doc setString:@"todo" forKey:@"owner"];
    [doc setString:@"task" forKey:@"createdAt"];
    [collection saveDocument:doc error:&error];
    // end::initializer[]
}

- (void) dontTestMutability {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:&error];

    // tag::update-document[]
    CBLDocument *doc = [collection documentWithID:@"xyz" error:&error];
    CBLMutableDocument *mutableDocument = [doc toMutable];
    [mutableDocument setString:@"apples" forKey:@"name"];
    [collection saveDocument:mutableDocument error:&error];
    // end::update-document[]
}

- (void) dontTestDeleteDocument {
    // tag::delete-document[]
    NSError *error;
    CBLDocument *document = [self.collection documentWithID:@"task-001" error:&error];
    if (document) {
        [self.collection deleteDocument:document error:&error];
    }
    // end::delete-document[]
}

- (void) dontTestDeleteDocumentFailOnConflict {
    // tag::delete-document-concurrency[]
    NSError *error;
    CBLDocument *document = [self.collection documentWithID:@"task-001" error:&error];
    if (document) {
        BOOL deleted = [self.collection deleteDocument:document
                                    concurrencyControl:kCBLConcurrencyControlFailOnConflict
                                                 error:&error];
        if (!deleted && error.code == CBLErrorConflict) {
            NSLog(@"The document changed after it was read.");
        }
    }
    // end::delete-document-concurrency[]
}

- (void) dontTestPurgeDocument {
    // tag::purge-document[]
    NSError *error;
    [self.collection purgeDocumentWithID:@"task-001" error:&error];
    // end::purge-document[]
}

- (void) dontTestTypedAcessors {
    CBLMutableDocument *doc = [[CBLMutableDocument alloc] init];

    // tag::date-getter[]
    [doc setValue:[NSDate date] forKey:@"createdAt"];
    NSDate *date = [doc dateForKey:@"createdAt"];
    // end::date-getter[]

    NSLog(@"Date:%@", date);
}



- (void) dontTestDataTypeUsage {
    // tag::datatype_usage[]
    // tag::datatype_usage_createdb[]
    // Get the database (and create it if it doesn’t exist).

    NSError *error;
    CBLDatabase *database = [[CBLDatabase alloc] initWithName:@"hoteldb" error:&error];
    CBLCollection *collection = [database defaultCollection:&error];

    // end::datatype_usage_createdb[]
    // tag::datatype_usage_createdoc[]
    // Create your new document
    // The lack of 'const' indicates this document is mutable
    CBLMutableDocument *mutableDoc = [[CBLMutableDocument alloc] init];


    // end::datatype_usage_createdoc[]
    // tag::datatype_usage_mutdict[]
    // Create and populate mutable dictionary
    // Create a new mutable dictionary and populate some keys/values
    CBLMutableDictionary *address = [[CBLMutableDictionary alloc] init];
    [address setString:@"1 Main st" forKey:@"street"];
    [address setString:@"San Francisco" forKey:@"city"];
    [address setString:@"CA" forKey:@"state"];
    [address setString:@"USA" forKey:@"country"];
    [address setString:@"90210" forKey:@"code"];

    // end::datatype_usage_mutdict[]
    // tag::datatype_usage_mutarray[]
    // Create and populate mutable array
    CBLMutableArray *phones = [[CBLMutableArray alloc] init];
    [phones addString:@"650-000-0000"];
    [phones addString:@"650-000-0001"];

    // end::datatype_usage_mutarray[]
    // tag::datatype_usage_populate[]
    // Initialize and populate the document

    // Add document type and hotel name as string
    [mutableDoc setString:@"hotel" forKey:@"type"];
    [mutableDoc setString:@"Hotel Java Mo" forKey:@"name"];

    // Add average room rate (float)
    [mutableDoc setFloat:121.75 forKey:@"room_rate"];

    // Add address (dictionary)
    [mutableDoc setDictionary:address forKey:@"address"];

    // Add phone numbers(array)
    [mutableDoc setArray:phones forKey:@"phones"];

    // end::datatype_usage_populate[]
    // tag::datatype_usage_persist[]
    [collection saveDocument:mutableDoc error:&error];

    // end::datatype_usage_persist[]
    // tag::datatype_usage_closedb[]
    if (![self.database close:&error])
        NSLog(@"Error closing db:%@", error);

    // end::datatype_usage_closedb[]

    // end::datatype_usage[]

}


- (void) dontTestDataTypeDictionary {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:&error];
    // tag::datatype_dictionary[]
    CBLDocument *doc = [collection documentWithID:@"doc1" error:&error];

    // Getting a dictionary value from the document
    CBLDictionary *dict = [doc dictionaryForKey:@"address"];

    // Access a value from the dictionary
    NSString *street = [dict stringForKey:@"street"];
    NSLog(@"Street:: %@", street);

    // Iterate dictionary
    for (NSString *key in dict) {
        id value = [dict valueForKey:key];
        NSLog(@"Value:: %@", value);
    }

    // Create a mutable copy
    CBLMutableDictionary *mutableDict = [dict toMutable];
    [mutableDict setString:@"1 Great sts" forKey:@"street"];
    // end::datatype_dictionary[]
}

- (void) dontTestDataTypeMutableDictionary {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::datatype_mutable_dictionary[]

    // Create a new mutable dictionary and populate some keys/values
    CBLMutableDictionary *dict = [[CBLMutableDictionary alloc] init];
    [dict setString:@"1 Main st" forKey:@"street"];
    [dict setString:@"San Francisco" forKey:@"city"];

    // Set the dictionary to a document and save the document
    CBLMutableDocument *doc = [[CBLMutableDocument alloc] init];
    [doc setDictionary:dict forKey:@"address"];
    NSError *error;
    [collection saveDocument:doc error:&error];
    // end::datatype_mutable_dictionary[]
}

- (void) dontTestDataTypeArray {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::datatype_array[]
    NSError *error;
    CBLDocument *doc = [collection documentWithID:@"doc1" error:&error];

    // Getting an array value from the document
    CBLArray *array = [doc arrayForKey:@"phones"];

    // Get element count
    NSUInteger count = array.count;
    NSLog(@"Count:: %lu", (unsigned long)count);

    // Access an array element by index
    if (count > 0) {
        id value = [array valueAtIndex:0];
        NSLog(@"Value:: %@", value);
    }

    // Iterate the array
    for (id value in array) {
        NSLog(@"Value:: %@", value);
    }

    // Create a mutable copy
    CBLMutableArray *mutableArray = [array toMutable];
    [mutableArray addString:@"650-000-0002"];
    // end::datatype_array[]
}

- (void) dontTestDataTypeMutableArray {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::datatype_mutable_array[]
    // Create a new mutable array and populate data into the array
    CBLMutableArray *array = [[CBLMutableArray alloc] init];
    [array addString:@"650-000-0000"];
    [array addString:@"650-000-0001"];

    // Set the array to a document and save the document
    CBLMutableDocument *doc = [[CBLMutableDocument alloc] init];
    [doc setArray:array forKey:@"address"];
    NSError *error;
    [collection saveDocument:doc error:&error];
    // end::datatype_mutable_array[]
}

- (void) dontTestBatchOperations {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];
    CBLDatabase* database = self.database;
    
    // tag::batch[]
    [database inBatch:&error usingBlock:^{
        for (int i = 0; i < 10; i++) {
            CBLMutableDocument *doc = [[CBLMutableDocument alloc] init];
            [doc setValue:@"user" forKey:@"type"];
            [doc setValue:[NSString stringWithFormat:@"user %d", i] forKey:@"name"];
            [doc setBoolean:NO forKey:@"admin"];

            NSError *err = nil;
            [collection saveDocument:doc error:&err];
        }
    }];
    // end::batch[]
}

- (void) dontTestChangeListener {
    CBLCollection *collection = [self.database defaultCollection:nil];
    __block CBLCollection *wCollection = collection;
    // tag::document-listener[]
    [collection addDocumentChangeListenerWithID:@"user.john" listener:^(CBLDocumentChange  *change) {
        NSError *error;
        CBLDocument *doc = [wCollection documentWithID:change.documentID error:&error];
        NSLog(@"Status ::%@)", [doc stringForKey:@"verified_account"]);
    }];
    // end::document-listener[]
}

- (void) dontTestDocumentExpiration {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::document-expiration[]
    // Purge the document one day from now
    NSDate *ttl = [[NSCalendar currentCalendar] dateByAddingUnit:NSCalendarUnitDay
                                                           value:1
                                                          toDate:[NSDate date]
                                                         options:0];
    [collection setDocumentExpirationWithID:@"doc123" expiration:ttl error:&error];

    // Reset expiration
    [collection setDocumentExpirationWithID:@"doc1" expiration:nil error:&error];

    // Query documents that will be expired in less than five minutes
    NSTimeInterval fiveMinutesFromNow = [[NSDate dateWithTimeIntervalSinceNow:60 * 5] timeIntervalSince1970];
    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult expression:[CBLQueryMeta id]]]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[[CBLQueryMeta expiration]
                                                lessThan:[CBLQueryExpression double:fiveMinutesFromNow]]];
    // end::document-expiration[]
    NSLog(@"%@", query);
}

- (void) dontTestBlob {
#if TARGET_OS_IPHONE
    NSError *error;
    CBLMutableDocument *newTask = [[CBLMutableDocument alloc] initWithID:@"task1"];
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::blob[]
    UIImage *appleImage = [UIImage imageNamed:@"avatar.jpg"];
    NSData *imageData = UIImageJPEGRepresentation(appleImage, 1.0);  // <.>

    CBLBlob *blob = [[CBLBlob alloc] initWithContentType:@"image/jpeg" data:imageData];  // <.>
    [newTask setBlob:blob forKey:@"avatar"]; // <.>
    [collection saveDocument:newTask error:&error];

    CBLDocument *savedTask = [collection documentWithID:@"task1" error:&error];
    CBLBlob *taskBlob = [savedTask blobForKey:@"avatar"];
    UIImage *taskImage = [UIImage imageWithData:taskBlob.content];
    // end::blob[]

    NSLog(@"%@", taskImage);
#endif
}

- (void) dontTest1xAttachment {
    CBLMutableDocument *doc = [[CBLMutableDocument alloc] initWithID:@"task1"];

    // tag::1x-attachment[]
    CBLDictionary *attachments = [doc dictionaryForKey:@"_attachments"];
    CBLBlob *avatar = [attachments blobForKey:@"avatar"];
    NSData *content = [avatar content];
    // end::1x-attachment[]

    NSLog(@"%@", content);
}

#pragma mark - Query

- (void) dontTestQueryGetAll {
    NSError *error;
    // tag::query-get-all[] 
    CBLCollection *collection = [self.database createCollectionWithName:@"hotel"
                                                                  scope:nil
                                                                  error:&error];
    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult expression:[CBLQueryMeta id]
                                                                              as:@"metaId"]]
                                         from:[CBLQueryDataSource collection:collection]];
    
    // end::query-get-all[]
    NSLog(@"query explain: %@", [query explain: &error]);
}

- (void) dontTestIndexing {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::query-index[]

    CBLValueIndexConfiguration* config = [[CBLValueIndexConfiguration alloc]
                                          initWithExpression:@[@"type", @"name"]];

    [collection createIndexWithName:@"TypeNameIndex" config:config error:&error];

    // end::query-index[]
}

- (void) dontTestPartialValueIndex {
    NSError* error;
    CBLCollection* collection = [self.database defaultCollection:nil];

    // tag::partial-value-index[]

    CBLValueIndexConfiguration* config = [[CBLValueIndexConfiguration alloc]
                                          initWithExpression:@[@"city"] where:@"type = \"hotel\""];

    [collection createIndexWithName:@"HotelCityIndex" config:config error:&error];

    // end::partial-value-index[]
}

- (void) dontTestPartialFullTextIndex {
    NSError* error;
    CBLCollection* collection = [self.database defaultCollection:nil];

    // tag::partial-full-text-index[]

    CBLFullTextIndexConfiguration* config = [[CBLFullTextIndexConfiguration alloc]
                                             initWithExpression:@[@"description"]
                                             where:@"type = \"hotel\""
                                             ignoreAccents:NO
                                             language:nil];

    [collection createIndexWithName:@"HotelDescIndex" config:config error:&error];

    // end::partial-full-text-index[]
}

- (void) dontTestIndexing_Querybuilder {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::query-index_Querybuilder[]
    CBLValueIndexItem *type = [CBLValueIndexItem property:@"type"];
    CBLValueIndexItem *name = [CBLValueIndexItem property:@"name"];
    CBLIndex *index = [CBLIndexBuilder valueIndexWithItems:@[type, name]];
    [collection createIndex:index name:@"TypeNameIndex" error:&error];
    // end::query-index_Querybuilder[]
}



- (void) dontTestSelect {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-select-meta[]
    CBLQuerySelectResult *name = [CBLQuerySelectResult property:@"name"];
    CBLQuery *query = [CBLQueryBuilder select:@[name]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[[[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression value:@"user"]] andExpression:
                                               [[CBLQueryExpression property:@"admin"] equalTo:[CBLQueryExpression boolean:NO]]]];

    NSEnumerator *rs = [query execute:&error];
    for (CBLQueryResult *result in rs) {
        NSLog(@"user name ::%@", [result stringAtIndex:0]);
    }
    // end::query-select-meta[]
}

- (void) dontTestSelectProps {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-select-props[]
    CBLQuerySelectResult *metaId = [CBLQuerySelectResult expression: CBLQueryMeta.id as:@"id"];
    CBLQuerySelectResult *type = [CBLQuerySelectResult property:@"type"];
    CBLQuerySelectResult *name = [CBLQuerySelectResult property:@"name"];
    CBLQuery *query = [CBLQueryBuilder select:@[metaId, type, name]
                                         from:[CBLQueryDataSource collection:collection]];

    NSEnumerator *rs = [query execute:&error];
    for (CBLQueryResult *result in rs) {
        NSLog(@"document id :: %@", [result stringForKey:@"id"]);
        NSLog(@"document name :: %@", [result stringForKey:@"name"]);
    }
    // end::query-select-props[]
}

- (void) dontTestSelectAll {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-select-all[]
    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult all]]
                                         from:[CBLQueryDataSource collection:collection]];
    // end::query-select-all[]

    NSLog(@"%@", query);
}

- (void) dontTestLiveQuery {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::live-query[]
    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult all]]
                                         from:[CBLQueryDataSource collection:collection]]; // <.>

    // Adds a query change listener.
    // Changes will be posted on the main queue.
    id<CBLListenerToken> token = [query addChangeListener:^(CBLQueryChange  *change) { // <.>
        for (CBLQueryResultSet *results in [change results]) {
            NSLog(@"%@", results);
            /* Update UI */
        }
    }]; // <.>

    // end::live-query[]

    // tag::stop-live-query[]
    [query removeChangeListenerWithToken:token]; // <.>
    // end::stop-live-query[]
}

- (void) dontTestWhere {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-where[]
    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult all]]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression string:@"hotel"]]
                                      groupBy:nil having:nil orderBy:nil
                                        limit:[CBLQueryLimit limit:[CBLQueryExpression integer:10]]];

    NSEnumerator *rs = [query execute:&error];
    for (CBLQueryResult *result in rs) {
        CBLDictionary *dict = [result valueForKey:@"travel-sample"];
        NSLog(@"document name ::%@", [dict stringForKey:@"name"]);
    }
    // end::query-where[]

    NSLog(@"%@", query);
}

- (void) dontTestQueryDeletedDocuments {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-deleted-documents[]
    // Query documents that have been deleted
    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult expression:CBLQueryMeta.id]]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:CBLQueryMeta.isDeleted];
    // end::query-deleted-documents[]
    NSLog(@"%@", query);
}

- (void) dontTestCollectionOperatorContains {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::query-collection-operator-contains[]
    CBLQuerySelectResult *id = [CBLQuerySelectResult expression:[CBLQueryMeta id]];
    CBLQuerySelectResult *name = [CBLQuerySelectResult property:@"name"];
    CBLQuerySelectResult *likes = [CBLQuerySelectResult property:@"public_likes"];

    CBLQueryExpression *type = [[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression string:@"hotel"]];
    CBLQueryExpression *contains = [CBLQueryArrayFunction contains:[CBLQueryExpression property:@"public_likes"]
                                                             value:[CBLQueryExpression string:@"Armani Langworth"]];

    CBLQuery *query = [CBLQueryBuilder select:@[id, name, likes]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[type andExpression:contains]];

    NSEnumerator *rs = [query execute:&error];
    for (CBLQueryResult *result in rs) {
        NSLog(@"public_likes ::%@", [[result arrayForKey:@"public_likes"] toArray]);
    }
    // end::query-collection-operator-contains[]
}

- (void) dontTestCollectionOperatorIn {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-collection-operator-in[]
    NSArray *values = @[[CBLQueryExpression property:@"first"],
                       [CBLQueryExpression property:@"last"],
                       [CBLQueryExpression property:@"username"]];

    [CBLQueryBuilder select:@[[CBLQuerySelectResult all]]
                       from:[CBLQueryDataSource collection:collection]
                      where:[[CBLQueryExpression string:@"Armani"] in:values]];
    // end::query-collection-operator-in[]
}

- (void) dontTestLikeOperator {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-like-operator[]
    CBLQuerySelectResult *id = [CBLQuerySelectResult expression:[CBLQueryMeta id]];
    CBLQuerySelectResult *country = [CBLQuerySelectResult property:@"country"];
    CBLQuerySelectResult *name = [CBLQuerySelectResult property:@"name"];

    CBLQueryExpression *type = [[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression string:@"landmark"]];
    CBLQueryExpression *like = [[CBLQueryFunction lower:[CBLQueryExpression property:@"name"]] like:[CBLQueryExpression string:@"royal engineers museum"]];

    CBLQuery *query = [CBLQueryBuilder select:@[id, country, name]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[type andExpression:like]];

    NSEnumerator *rs = [query execute:&error];
    for (CBLQueryResult *result in rs) {
        NSLog(@"name property ::%@", [result stringForKey:@"name"]);
    }
    // end::query-like-operator[]
}

- (void) dontTestWildCardMatch {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-like-operator-wildcard-match[]
    CBLQuerySelectResult *id = [CBLQuerySelectResult expression:[CBLQueryMeta id]];
    CBLQuerySelectResult *country = [CBLQuerySelectResult property:@"country"];
    CBLQuerySelectResult *name = [CBLQuerySelectResult property:@"name"];

    CBLQueryExpression *type = [[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression string:@"landmark"]];
    CBLQueryExpression *like = [[CBLQueryFunction lower:[CBLQueryExpression property:@"name"]] like:[CBLQueryExpression string:@"eng%e%"]];

    CBLQueryLimit *limit = [CBLQueryLimit limit:[CBLQueryExpression integer:10]];

    CBLQuery *query = [CBLQueryBuilder select:@[id, country, name]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[type andExpression:like]
                                      groupBy:nil having:nil orderBy:nil
                                        limit:limit];
    // end::query-like-operator-wildcard-match[]

    NSLog(@"%@", query);
}

- (void) dontTestWildCardCharacterMatch {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-like-operator-wildcard-character-match[]
    CBLQuerySelectResult *id = [CBLQuerySelectResult expression:[CBLQueryMeta id]];
    CBLQuerySelectResult *country = [CBLQuerySelectResult property:@"country"];
    CBLQuerySelectResult *name = [CBLQuerySelectResult property:@"name"];

    CBLQueryExpression *type = [[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression string:@"landmark"]];
    CBLQueryExpression *like = [[CBLQueryExpression property:@"name"] like:[CBLQueryExpression string:@"eng____r"]];

    CBLQueryLimit *limit = [CBLQueryLimit limit:[CBLQueryExpression integer:10]];

    CBLQuery *query = [CBLQueryBuilder select:@[id, country, name]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[type andExpression:like]
                                      groupBy:nil having:nil orderBy:nil
                                        limit:limit];
    // end::query-like-operator-wildcard-character-match[]

    NSLog(@"%@", query);
}

- (void) dontTestRegexMatch {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-regex-operator[]
    CBLQuerySelectResult *id = [CBLQuerySelectResult expression:[CBLQueryMeta id]];
    CBLQuerySelectResult *name = [CBLQuerySelectResult property:@"name"];

    CBLQueryExpression *type = [[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression string:@"landmark"]];
    CBLQueryExpression *regex = [[CBLQueryExpression property:@"name"] regex:[CBLQueryExpression string:@"\\bEng.*e\\b"]];

    CBLQueryLimit *limit = [CBLQueryLimit limit:[CBLQueryExpression integer:10]];

    CBLQuery *query = [CBLQueryBuilder select:@[id, name]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[type andExpression:regex]
                                      groupBy:nil having:nil orderBy:nil
                                        limit:limit];
    // end::query-regex-operator[]

    NSLog(@"%@", query);
}

- (void) dontTestJoin {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-join[]
    CBLQuerySelectResult *name = [CBLQuerySelectResult
                                  expression:[CBLQueryExpression property:@"name" from:@"airline"]];
    CBLQuerySelectResult *callsign = [CBLQuerySelectResult
                                      expression:[CBLQueryExpression property:@"callsign" from:@"airline"]];
    CBLQuerySelectResult *dest = [CBLQuerySelectResult
                                  expression:[CBLQueryExpression property:@"destinationairport" from:@"route"]];
    CBLQuerySelectResult *stops = [CBLQuerySelectResult
                                   expression:[CBLQueryExpression property:@"stops" from:@"route"]];
    CBLQuerySelectResult *airline = [CBLQuerySelectResult
                                     expression:[CBLQueryExpression property:@"airline" from:@"route"]];

    CBLQueryJoin *join = [CBLQueryJoin join:[CBLQueryDataSource collection:collection
                                                                      as:@"route"]
                                         on:[[CBLQueryMeta idFrom:@"airline"]
                                             equalTo:[CBLQueryExpression property:@"airlineid"
                                                                             from:@"route"]]];

    CBLQueryExpression *typeRoute = [[CBLQueryExpression property:@"type" from:@"route"]
                                     equalTo:[CBLQueryExpression string:@"route"]];
    CBLQueryExpression *typeAirline = [[CBLQueryExpression property:@"type" from:@"airline"]
                                       equalTo:[CBLQueryExpression string:@"airline"]];
    CBLQueryExpression *sourceRIX = [[CBLQueryExpression property:@"sourceairport" from:@"route"]
                                     equalTo:[CBLQueryExpression string:@"RIX"]];

    CBLQuery *query = [CBLQueryBuilder select:@[name, callsign, dest, stops, airline]
                                         from:[CBLQueryDataSource collection:collection as:@"airline"]
                                         join:@[join]
                                        where:[[typeRoute andExpression:typeAirline] andExpression:sourceRIX]];
    // end::query-join[]

    NSLog(@"%@", query);
}

- (void) dontTestGroupBy {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-groupby[]
    CBLQuerySelectResult *count = [CBLQuerySelectResult expression:[CBLQueryFunction count:[CBLQueryExpression all]]];
    CBLQuerySelectResult *country = [CBLQuerySelectResult property:@"country"];
    CBLQuerySelectResult *tz = [CBLQuerySelectResult property:@"tz"];

    CBLQueryExpression *type = [[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression string:@"airport"]];
    CBLQueryExpression *geoAlt = [[CBLQueryExpression property:@"geo.alt"] greaterThanOrEqualTo:[CBLQueryExpression integer:300]];

    CBLQuery *query = [CBLQueryBuilder select:@[count, country, tz]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[type andExpression:geoAlt]
                                      groupBy:@[[CBLQueryExpression property:@"country"],
                                                [CBLQueryExpression property:@"tz"]]];
    // end::query-groupby[]

    NSLog(@"%@", query);
}

- (void) dontTestOrderBy {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-orderby[]
    CBLQuerySelectResult *id = [CBLQuerySelectResult expression:[CBLQueryMeta id]];
    CBLQuerySelectResult *title = [CBLQuerySelectResult property:@"title"];

    CBLQuery *query = [CBLQueryBuilder select:@[id, title]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:[[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression string:@"hotel"]]
                                      orderBy:@[[[CBLQueryOrdering property:@"title"] descending]]];
    // end::query-orderby[]

    NSLog(@"%@", query);
}


- (void) dontTestExplainAll {
    CBLCollection *collection = [self.database defaultCollection:nil];
    NSError *error;
    // tag::query-explain-all[]
    CBLQuery *query =
        [CBLQueryBuilder
            select:@[[CBLQuerySelectResult all]]
            from:[CBLQueryDataSource collection:collection]
            where:[[CBLQueryExpression property:@"type"]
                   equalTo:[CBLQueryExpression string:@"university"]]
//            groupBy:@[[CBLQueryExpression property:@"country"]] // <.>
                          orderBy:@[[[CBLQueryOrdering property:@"title"] descending]] // <.>
       ];

    NSLog(@"%@", [query explain:&error]); // <.>

      // end::query-explain-all[]
}
- (void) dontTestExplainLike {
    CBLCollection *collection = [self.database defaultCollection:nil];
    NSError *error;
    // tag::query-explain-like[]
    CBLQueryExpression *type =
        [[CBLQueryExpression property:@"type"]
            like:[CBLQueryExpression string:@"%hotel%"]];
    CBLQueryExpression *name =
        [[CBLQueryExpression property:@"name"]
            like:[CBLQueryExpression string:@"%royal%"]];

    CBLQuery *query =
        [CBLQueryBuilder
            select:@[[CBLQuerySelectResult all]]
            from:[CBLQueryDataSource collection:collection]
            where:[type andExpression:name]
        ];
      NSLog(@"%@", [query explain:&error]); // <.>

      // end::query-explain-like[]

}
- (void) dontTestExplainNoPfx {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::query-explain-nopfx[]
    CBLQueryExpression *type =
        [[CBLQueryExpression property:@"type"]
            like:[CBLQueryExpression string:@"hotel%"]]; // <.>
    CBLQueryExpression *name =
        [[CBLQueryExpression property:@"name"]
            like:[CBLQueryExpression string:@"%royal%"]];

    CBLQuery *query =
        [CBLQueryBuilder
            select:@[[CBLQuerySelectResult all]]
            from:[CBLQueryDataSource collection:collection]
            where:[type andExpression:name]
        ];

    NSLog(@"%@", [query explain:&error]);

    // end::query-explain-nopfx[]
}

- (void) dontTestExplainFunction {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::query-explain-function[]
    CBLQueryExpression *type =
        [[CBLQueryFunction lower:[CBLQueryExpression property:@"type"]]
            equalTo:[CBLQueryExpression string:@"hotel"]]; // <.>
    CBLQueryExpression *name =
        [[CBLQueryExpression property:@"name"]
            like:[CBLQueryExpression string:@"%royal%"]];

    CBLQuery *query =
        [CBLQueryBuilder
            select:@[[CBLQuerySelectResult all]]
                from:[CBLQueryDataSource collection:collection]
                where:[type andExpression:name]];

    NSLog(@"%@", [query explain:&error]);

    // end::query-explain-function[]
}

- (void) dontTestExplainNoFunction {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];
      // tag::query-explain-nofunction[]
    CBLQueryExpression *type =
        [[CBLQueryExpression property:@"type"]
            equalTo:[CBLQueryExpression string:@"hotel"]]; // <.>
    CBLQueryExpression *name =
        [[CBLQueryExpression property:@"name"]
            like:[CBLQueryExpression string:@"%royal%"]];

    CBLQuery *query =
        [CBLQueryBuilder
            select:@[[CBLQuerySelectResult all]]
            from:[CBLQueryDataSource collection:collection]
            where:[type andExpression:name]
        ];

    NSLog(@"%@", [query explain:&error]);

      // end::query-explain-nofunction[]

}



- (void) dontTestCreateFullTextIndex {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::fts-index[]
    // Insert documents
    NSArray *overviews = @[@"Handy for the nice beaches in Southport", @"Close to Turnpike.", @"By Michigan football's Big House"];
    for (NSString *overview in overviews) {
        CBLMutableDocument *doc = [[CBLMutableDocument alloc] init];
        [doc setString:@"hotel" forKey:@"type"];
        [doc setString:overview forKey:@"overview"];
        [collection saveDocument:doc error:&error];
    }

    // Create index
    CBLFullTextIndexConfiguration* config = [[CBLFullTextIndexConfiguration alloc]
                                             initWithExpression: @[@"overview"]
                                             ignoreAccents: NO
                                             language: nil];

    [collection createIndexWithName: @"overviewFTSIndex" config:config error: &error];

    // end::fts-index[]
}

- (void) dontTestFullTextSearch {
    NSError *error;

    // tag::fts-query[]
    NSString *ftsQueryString =
    @"SELECT META().id FROM _ WHERE MATCH(overviewFTSIndex, 'Michigan') ORDER BY RANK(overviewFTSIndex)";
    CBLQuery *ftsQuery = [self.database createQuery:ftsQueryString error:&error];

    CBLQueryResultSet *resultSet = [ftsQuery execute:&error];
    NSArray* results  = [resultSet allResults];
    for (CBLQueryResult *result in results) {
        NSLog(@"document id %@", [result stringAtIndex:0]);
    }
    // end::fts-query[]
}




- (void) dontTestCreateFullTextIndex_Querybuilder {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::fts-index_Querybuilder[]
    // Insert documents
    NSArray *overviews = @[@"Handy for the nice beaches in Southport", @"Close to Turnpike.", @"By Michigan football's Big House"];
    for (NSString *overview in overviews) {
        CBLMutableDocument *doc = [[CBLMutableDocument alloc] init];
        [doc setString:@"hotel" forKey:@"type"];
        [doc setString:overview forKey:@"overview"];
        [collection saveDocument:doc error:&error];
    }

    // Create index
    CBLFullTextIndex *index = [CBLIndexBuilder fullTextIndexWithItems:@[[CBLFullTextIndexItem property:@"overview"]]];
    index.ignoreAccents = NO;
    [collection createIndex:index name:@"overviewFTSIndex" error:&error];
    // end::fts-index_Querybuilder[]
}

- (void) dontTestFullTextSearch_Querybuilder {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::fts-query_Querybuilder[]
    id exp = [CBLQueryExpression fullTextIndex:@"overviewFTSIndex"];
    CBLQueryExpression *where = [CBLQueryFullTextFunction matchWithIndex:exp query:@"'michigan'"];
    
    CBLQuery *query =
      [CBLQueryBuilder
        select:@[[CBLQuerySelectResult expression:[CBLQueryMeta id]]]
        from:[CBLQueryDataSource collection:collection]
        where:where];

    NSEnumerator *rs = [query execute:&error];
    for (CBLQueryResult *result in rs) {
        NSLog(@"document id %@", [result stringAtIndex:0]);
    }
    // end::fts-query_Querybuilder[]
}

- (void) dontTestCreateFullTextIndexLanguage {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::fts-index-language[]
    CBLFullTextIndexConfiguration *config =
      [[CBLFullTextIndexConfiguration alloc] initWithExpression:@[@"overview"]
                                                  ignoreAccents:YES
                                                       language:@"en"];

    [collection createIndexWithName:@"overviewFTSIndex" config:config error:&error];
    // end::fts-index-language[]
}









#pragma mark - Replication

/* The `tag::replication[]` example is inlined in objc.adoc */

- (void) dontTestEnableReplicatorLogging {
    // tag::replication-logging[]
    // Replicator
    CBLDatabase.log.console.level = kCBLLogLevelVerbose;
    CBLDatabase.log.console.domains = kCBLLogDomainReplicator;

    // Network
    CBLDatabase.log.console.level = kCBLLogLevelVerbose;
    CBLDatabase.log.console.domains = kCBLLogDomainNetwork;
    // end::replication-logging[]
}

- (void) dontTestReplicationBasicAuthentication {
    CBLCollection *collection = [self.database defaultCollection:nil];
    
    // tag::basic-authentication[]
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    replConfig.authenticator = [[CBLBasicAuthenticator alloc] initWithUsername:@"john" password:@"pass"];
    [replConfig addCollection:collection config:nil];

    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];
    [self.replicator start];
    // end::basic-authentication[]
}

- (void) dontTestReplicationSessionAuthentication {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::session-authentication[]
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    replConfig.authenticator = [[CBLSessionAuthenticator alloc] initWithSessionID:@"904ac010862f37c8dd99015a33ab5a3565fd8447"];
    [replConfig addCollection:collection config:nil];

    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];
    [self.replicator start];
    // end::session-authentication[]
}

- (void) dontTestReplicatorStatus {
    CBLCollection *collection = [self.database defaultCollection:nil];
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:nil];
    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];

    // tag::replication-status[]
    [self.replicator addChangeListener:^(CBLReplicatorChange *change) {
        if (change.status.activity == kCBLReplicatorStopped) {
            NSLog(@"Replication stopped");
        }
    }];
    // end::replication-status[]
}


//  BEGIN PendingDocuments IB -- 11/Feb/21 --
- (void) testReplicationPendingDocs {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::replication-pendingdocuments[]

    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    replConfig.replicatorType = kCBLReplicatorTypePush;
    [replConfig addCollection:collection config:nil];

    // tag::replication-push-pendingdocumentids[]
    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];

    // Get list of pending doc IDs
    NSError *err = nil;
    NSSet *pendingDocIds = [self.replicator pendingDocumentIDsForCollection:collection error:&err]; // <.>

    // end::replication-push-pendingdocumentids[]

    if ([pendingDocIds count] > 0) {

        NSLog(@"There are %lu documents pending", (unsigned long)[pendingDocIds count]);

        [self.replicator addChangeListener:^(CBLReplicatorChange *change) {

            NSLog(@"Replicator activity level is %u", change.status.activity);
            // iterate and report-on the pending doc IDs  in 'mydocids'
            for (NSString *docID in pendingDocIds) {

                // tag::replication-push-isdocumentpending[]
                NSError *err = nil;
                if (![change.replicator isDocumentPending:docID collection:collection error:&err]) { // <.>
                    NSLog(@"Doc ID %@ now pushed", docID);
                }
                // end::replication-push-isdocumentpending[]
            }

        }];
        [self.replicator start];

    };

    // end::replication-pendingdocuments[]
}
//  END PendingDocuments IB -- 11/Feb/21 --


- (void) dontTestReplicatorDocumentEvent {
    CBLCollection *collection = [self.database defaultCollection:nil];
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:nil];
    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];

    // tag::add-document-replication-listener[]
    id token = [self.replicator addDocumentReplicationListener:^(CBLDocumentReplication  *replication) {
        NSLog(@"Replication type ::%@", replication.isPush ? @"Push" :@"Pull");
        for (CBLReplicatedDocument *doc in replication.documents) {
            if (doc.error == nil) {
                NSLog(@"Doc ID ::%@", doc.id);
                if ((doc.flags & kCBLDocumentFlagsDeleted) == kCBLDocumentFlagsDeleted) {
                    NSLog(@"Successfully replicated a deleted document");
                }
            } else {
                // There was an error
            }
        }
    }];

    [self.replicator start];
    // end::add-document-replication-listener[]

    // tag::remove-document-replication-listener[]
    [self.replicator removeChangeListenerWithToken:token];
    // end::remove-document-replication-listener[]
}

- (void) dontTestPurgeServerDeletions: (CBLCollection *)collection {
    // tag::purge-server-deletions[]
    id token = [self.replicator addDocumentReplicationListener:^(CBLDocumentReplication *replication) {
        if (replication.isPush) {
            return;
        }

        for (CBLReplicatedDocument *doc in replication.documents) {
            BOOL deleted = (doc.flags & kCBLDocumentFlagsDeleted) == kCBLDocumentFlagsDeleted;
            if (doc.error == nil && deleted) {
                NSError *error = nil;
                if (![collection purgeDocumentWithID:doc.id error:&error]) {
                    NSLog(@"Cannot purge document %@: %@", doc.id, error);
                }
            }
        }
    }];
    // end::purge-server-deletions[]
}

// tag::sgw-act-rep-network-interface[]
- (void) dontTestCustomReplicationNetworkInterface {
    CBLCollection *collection = [self.database defaultCollection:nil];
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *endpoint = [[CBLURLEndpoint alloc] initWithURL:url];

    // tag::replication-custom-header[]
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:endpoint];
    [replConfig addCollection:collection config:nil];
    replConfig.networkInterface = @"en0";
    // end::replication-custom-header[]
}

// end::sgw-act-rep-network-interface[]

- (void) dontTestCustomReplicationHeader {
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *endpoint = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::replication-custom-header[]
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:endpoint];
    [replConfig addCollection:collection config:nil];
    replConfig.headers = @{@"CustomHeaderName" :@"Value"};
    // end::replication-custom-header[]
}

- (void) dontTestBearerTokenAuthentication:(NSString *)idToken {
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::bearer-token-authentication[]
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/mydatabase"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:nil];
    replConfig.headers = @{@"Authorization": [NSString stringWithFormat:@"Bearer %@", idToken]};

    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];
    [self.replicator start];
    // end::bearer-token-authentication[]
}

- (void) dontTestHandlingReplicationError {
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLCollection *collection = [self.database defaultCollection:nil];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:nil];
    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];

    // tag::replication-error-handling[]
    [self.replicator addChangeListener:^(CBLReplicatorChange *change) {
        if (change.status.error) {
            NSLog(@"Error code:%ld", change.status.error.code);
        }
    }];
    // end::replication-error-handling[]
}

- (void) dontTestReplicationResetCheckpoint {
    BOOL restCheckpoint = NO;
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLCollection *collection = [self.database defaultCollection:nil];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:nil];
    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];

    // tag::replication-reset-checkpoint[]
    if (restCheckpoint)
        [self.replicator startWithReset:restCheckpoint]; // <.>

    // end::replication-reset-checkpoint[]
}

- (void) dontTestReplicationPushFilter {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::replication-push-filter[]
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    
    CBLCollectionConfiguration *collectionConfig = [[CBLCollectionConfiguration alloc] init];
    collectionConfig.pushFilter = ^BOOL(CBLDocument *doc, CBLDocumentFlags flags) { // <1>
        if ([[doc stringForKey:@"type"] isEqualToString:@"draft"]) {
            return false;
        }
        return true;
    };
    
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:collectionConfig];

    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];
    [self.replicator start];
    // end::replication-push-filter[]
}

- (void) dontTestReplicationPullFilter {
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::replication-pull-filter[]
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    
    CBLCollectionConfiguration *collectionConfig = [[CBLCollectionConfiguration alloc] init];
    collectionConfig.pullFilter = ^BOOL(CBLDocument *doc, CBLDocumentFlags flags) { // <1>
        if ((flags & kCBLDocumentFlagsDeleted) == kCBLDocumentFlagsDeleted) {
            return false;
        }
        return true;
    };
    
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:collectionConfig];

    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];
    [self.replicator start];
    // end::replication-pull-filter[]
}

//  Added 2/Feb/21 - Ian Bridge
- (void) dontTestCustomRetryConfig {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::replication-retry-config[]
    id target = [[CBLURLEndpoint alloc] initWithURL:[NSURL URLWithString:@"ws://foo.cbl.com/db"]];

    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:nil];
    replConfig.replicatorType = kCBLReplicatorTypePush;
    replConfig.continuous = YES;
    //  other config as required . . .

    // tag::replication-heartbeat[]
    replConfig.heartbeat = 150; // <.>

    // end::replication-heartbeat[]
    // tag::replication-maxattempts[]
    replConfig.maxAttempts = 20; // <.>

    // end::replication-maxattempts[]
    // tag::replication-maxattemptwaittime[]
    replConfig.maxAttemptWaitTime = 600; // <.>

    // end::replication-maxattemptwaittime[]
    //  other config as required . . .
    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];

    // end::replication-retry-config[]
}


#ifdef COUCHBASE_ENTERPRISE
- (void) dontTestDatabaseReplica {
    CBLDatabase* database = self.database;
    /* EE feature:code below might throw a compilation error
     if it's compiled against CBL Swift Community. */
    // tag::database-replica[]
    CBLDatabaseEndpoint *targetDatabase = [[CBLDatabaseEndpoint alloc] initWithDatabase:self.otherDB];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:targetDatabase];
    replConfig.replicatorType = kCBLReplicatorTypePush;
    
    NSError* error = nil;
    CBLCollection *collection = [database collectionWithName:@"collection1" scope:@"scope1" error:&error];
    [replConfig addCollection:collection config:nil];

    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];
    [self.replicator start];
    // end::database-replica[]
}
#endif

- (void) dontTestCertificatePinning {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // Active - Example 4
    // tag::certificate-pinning[]
    // tag::p2p-act-rep-config-cacert-pinned[]
    NSURL *certURL = [[NSBundle mainBundle] URLForResource:@"cert" withExtension:@"cer"];
    NSData *data = [[NSData alloc] initWithContentsOfURL:certURL];
    SecCertificateRef certificate = SecCertificateCreateWithData(NULL, (__bridge CFDataRef)data);

    NSURL *url = [NSURL URLWithString:@"wss://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];

    
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:nil];
    replConfig.pinnedServerCertificate = (SecCertificateRef)CFAutorelease(certificate);

    // end::p2p-act-rep-config-cacert-pinned[]
    // end::certificate-pinning[]
    NSLog(@"%@", replConfig);
}

- (NSData*) dataFromResource:(NSString*)file ofType:(NSString*)type {
    return [NSData data];
}

- (void) dontTestGettingStarted {
    // tag::getting-started[]
    // Get the database (and create it if it doesn’t exist).
    NSError *error;
    self.database = [[CBLDatabase alloc] initWithName:@"mydb" error:&error];
    CBLCollection *collection = [self.database createCollectionWithName:@"mycol"
                                                                  scope:@"myscope"
                                                                  error:&error];

    // Create a new document (i.e. a record) in the database.
    CBLMutableDocument *mutableDoc = [[CBLMutableDocument alloc] init];
    [mutableDoc setFloat:2.0 forKey:@"version"];
    [mutableDoc setString:@"SDK" forKey:@"type"];

    // Save it to the database.
    [collection saveDocument:mutableDoc error:&error];

    // Update a document.
    CBLMutableDocument *mutableDoc2 = [[collection documentWithID:mutableDoc.id error:&error] toMutable];
    [mutableDoc2 setString:@"Swift" forKey:@"language"];
    [collection saveDocument:mutableDoc2 error:&error];

    CBLDocument *doc = [collection documentWithID:mutableDoc2.id error:&error];
    // Log the document ID (generated by the database)
    // and properties
    NSLog(@"Document ID ::%@", doc.id);
    NSLog(@"Learning %@", [doc stringForKey:@"language"]);

    // Create a query to fetch documents of type SDK.
    CBLQueryExpression *type = [[CBLQueryExpression property:@"type"] equalTo:[CBLQueryExpression string:@"SDK"]];
    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult all]]
                                          from:[CBLQueryDataSource collection:collection]
                                         where:type];

    // Run the query
    CBLQueryResultSet *results = [query execute:&error];
    NSLog(@"Number of rows ::%lu", (unsigned long)[[results allResults] count]);

    // Create replicators to push and pull changes to and from the cloud.
    NSURL *url = [[NSURL alloc] initWithString:@"ws://localhost:4984/getting-started-db"];
    CBLURLEndpoint *targetEndpoint = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:targetEndpoint];
    [replConfig addCollection:collection config:nil];
    replConfig.replicatorType = kCBLReplicatorTypePushAndPull;

    // Add authentication.
    replConfig.authenticator = [[CBLBasicAuthenticator alloc] initWithUsername:@"john" password:@"pass"];

    // Create replicator (make sure to add an ivar)
    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];

    // Listen to replicator change events.
    [self.replicator addChangeListener:^(CBLReplicatorChange *change) {
        if (change.status.error) {
            NSLog(@"Error code:%ld", change.status.error.code);
        }
    }];

    // Start replication
    [self.replicator start];
    // end::getting-started[]
}

- (void) dontTestPredictiveModel {
    NSError *error;
    CBLDatabase* database = self.database;
    CBLCollection* collection = [database defaultCollection: &error];
    

    // tag::register-model[]
    ImageClassifierModel *model = [[ImageClassifierModel alloc] init];
    [[CBLDatabase prediction] registerModel:model withName:@"ImageClassifier"];
    // end::register-model[]

    // tag::predictive-query-value-index[]
    NSString *expression = @"prediction(ImageClassifier, {\"photo\": photo}).label";
    CBLValueIndexConfiguration *config = [[CBLValueIndexConfiguration alloc] initWithExpression:@[expression]];
    [collection createIndexWithName:@"value-index-image-classifier" config:config error:&error];
    // end::predictive-query-value-index[]

    // tag::unregister-model[]
    [[CBLDatabase prediction] unregisterModelWithName:@"ImageClassifier"];
    // end::unregister-model[]
}

- (void) dontTestPredictiveIndex {
    NSError *error;
    CBLDatabase* database = self.database;
    CBLCollection* collection = [database defaultCollection: &error];

    // tag::predictive-query-predictive-index[]
    CBLQueryExpression *input = [CBLQueryExpression dictionary:@{@"photo":[CBLQueryExpression property:@"photo"]}];

    CBLPredictiveIndex *index = [CBLIndexBuilder predictiveIndexWithModel:@"ImageClassifier" input:input properties:nil];
    [collection createIndex:index name:@"predictive-index-image-classifier" error:&error];
    // end::predictive-query-predictive-index[]
}

- (void) dontTestPredictiveQuery {
    NSError *error;

    // tag::predictive-query[]
    NSString *sql = @"SELECT META().id "
                     "FROM _default.images "
                     "WHERE prediction(ImageClassifier, {\"photo\": photo}).label = \"car\" "
                     "AND prediction(ImageClassifier, {\"photo\": photo}).probability >= 0.8";
    CBLQuery *query = [self.database createQuery:sql error:&error];

    CBLQueryResultSet *results = [query execute:&error];
    if (!results) {
        NSLog(@"Query failed: %@", error);
        return;
    }
    for (CBLQueryResult *result in results) {
        NSLog(@"document id %@", [result stringAtIndex:0]);
    }
    // end::predictive-query[]
}

- (void) dontTestCoreMLPredictiveModel {
    NSError *error;

    // tag::coreml-predictive-model[]
    // Load MLModel from `ImageClassifier.mlmodel`
    NSURL *modelURL = [[NSBundle mainBundle] URLForResource:@"ImageClassifier" withExtension:@"mlmodel"];
    NSURL *compiledModelURL = [MLModel compileModelAtURL:modelURL error:&error];
    MLModel *model = [MLModel modelWithContentsOfURL:compiledModelURL error:&error];
    CBLCoreMLPredictiveModel *predictiveModel = [[CBLCoreMLPredictiveModel alloc] initWithMLModel:model];

    // Register model
    [[CBLDatabase prediction] registerModel:predictiveModel withName:@"ImageClassifier"];
    // end::coreml-predictive-model[]
}

- (void) dontTestReplicatorConflictResolver {
    NSError *error;
    self.database = [[CBLDatabase alloc] initWithName:@"mydb" error:&error];
    CBLCollection *collection = [self.database defaultCollection:nil];
    
    // tag::replication-conflict-resolver[]
    NSURL *url = [[NSURL alloc] initWithString:@"ws://localhost:4984/getting-started-db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLCollectionConfiguration *collectionConfig = [[CBLCollectionConfiguration alloc] init];
    collectionConfig.conflictResolver = [[LocalWinConflictResolver alloc] init];
    
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:collectionConfig];

    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig];
    [self.replicator start];
    // end::replication-conflict-resolver[]
}

- (void) dontTestSaveWithConflictHandler {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::update-document-with-conflict-handler[]
    CBLDocument *doc = [collection documentWithID:@"xyz" error:&error];
    CBLMutableDocument *mutableDocument = [doc toMutable];
    [mutableDocument setString:@"apples" forKey:@"name"];

    [collection saveDocument:mutableDocument
           conflictHandler:^BOOL(CBLMutableDocument *new, CBLDocument *current) {
               NSDictionary *currentDict = current.toDictionary;
               NSDictionary *newDict = new.toDictionary;

               NSMutableDictionary *result = [NSMutableDictionary dictionaryWithDictionary:currentDict];
               [result addEntriesFromDictionary:newDict];
               [new setData:result];
               return YES;
           }
                     error:&error];
    // end::update-document-with-conflict-handler[]
}

#pragma mark - URLListener

- (BOOL) isValidCredentials:(NSString*)u password:(NSString*)p { return YES; } // helper
- (BOOL) isValidCertificates:(NSArray*)certs { return YES; } // helper

- (void) dontTestInitListener {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::init-urllistener[]
    CBLURLEndpointListenerConfiguration *endpointConfig = [[CBLURLEndpointListenerConfiguration alloc] initWithCollections:[NSArray arrayWithObject:collection]];
    endpointConfig.tlsIdentity = nil; // Use with anonymous self signed cert
    endpointConfig.authenticator = [[CBLListenerPasswordAuthenticator alloc]
                            initWithBlock:^BOOL( NSString *username, NSString *password) {
        return [self isValidCredentials:username password:password];
    }];

    self.listener = [[CBLURLEndpointListener alloc] initWithConfig:endpointConfig];
    // end::init-urllistener[]
}

- (void) dontTestListenerStart {
    NSError *error = nil;

    // tag::start-urllistener[]
    BOOL success = [self.listener startWithError:&error];
    if (!success) {
        NSLog(@"Cannot start the listener:%@", error);
    }
    // end::start-urllistener[]
}

- (void) dontTestListenerStop {
    // tag::stop-urllistener[]
    [self.listener stop];
    // end::stop-urllistener[]
}

- (void) dontTestCreateSelfSignedCert {
    NSError *error = nil;
    CBLTLSIdentity *identity = nil;
    // <site-rooot>/objc/advance/objc-p2psync-websocket-using-passive.html
    // Example-6
    // tag::create-self-signed-cert[]
    // tag::listener-config-tls-id-SelfSigned[]

    NSDictionary *attrs = @{ kCBLCertAttrCommonName:@"Couchbase Inc" };
    identity =
      [CBLTLSIdentity createIdentityForServer:YES /* isServer */
        attributes:attrs
        expiration:[NSDate dateWithTimeIntervalSinceNow:86400]
        label:@"Server-Cert-Label"
        error:&error];
    // end::listener-config-tls-id-SelfSigned[]
    // end::create-self-signed-cert[]
}

- (void) dontTestListenerCertificateAuthenticatorRootCert {
    CBLURLEndpointListenerConfiguration *config;

    // Example 8-tab1
    // tag::listener-certificate-authenticator-root-urllistener[]
    // tag::listener-config-client-auth-root[]

    NSURL *certURL = [[NSBundle mainBundle] URLForResource:@"cert" withExtension:@"cer"];
    NSData *data = [[NSData alloc] initWithContentsOfURL:certURL];
    SecCertificateRef rootCertRef = SecCertificateCreateWithData(NULL, (__bridge CFDataRef)data);

    config.authenticator = [[CBLListenerCertificateAuthenticator alloc]
                            initWithRootCerts:@[(id)CFBridgingRelease(rootCertRef)]];
    // end::listener-config-client-auth-root[]
    // end::listener-certificate-authenticator-root-urllistener[]
}

- (void) dontTestListenerCertificateAuthenticatorCallback {
    CBLURLEndpointListenerConfiguration *config;
    // Example 8-tab2
    // tag::listener-certificate-authenticator-callback-urllistener[]
    // tag::listener-config-client-auth-lambda[]

    CBLListenerCertificateAuthenticator *listenerAuth =
    [[CBLListenerCertificateAuthenticator alloc] initWithBlock:^BOOL(NSArray *certs) {
        return [self isValidCertificates:certs];
    }];

    config.authenticator = listenerAuth;
    // end::listener-config-client-auth-lambda[]
    // end::listener-certificate-authenticator-callback-urllistener[]
}

# pragma mark - QUERY RESULT SET HANDLING EXAMPLES

- (void) dontTestQuerySyntaxJson {
    
    CBLDatabase *database = self.database;
    // tag::query-syntax-all[]
    NSError *error;
    CBLCollection* collection = [database createCollectionWithName:@"hotels" scope:nil error:&error];

    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult all]]
                                             from:[CBLQueryDataSource collection:collection]]; // <.>

    // end::query-syntax-all[]


    // tag::query-access-all[]
    CBLQueryResultSet *results = [query execute:&error];

    for (CBLQueryResult *result in results) {

        NSDictionary *data = [result valueAtIndex:0];

        // Use dictionary values
        NSLog(@"id = %@", [data valueForKey:@"id"]);
        NSLog(@"name = %@", [data valueForKey:@"name"]);
        NSLog(@"type = %@", [data valueForKey:@"type"]);
        NSLog(@"city = %@", [data valueForKey:@"city"]);

    } // end for

    // end::query-access-all[]
}

- (void) dontTestQueryAccessJson {
    NSError *error;
    CBLCollection *collection = [self.database defaultCollection:&error];

    // tag::query-access-json[]
    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult expression:[CBLQueryMeta id]],
                                                [CBLQuerySelectResult property:@"name"],
                                                [CBLQuerySelectResult property:@"city"],
                                                [CBLQuerySelectResult property:@"type"]]
                                         from:[CBLQueryDataSource collection:collection]];

    CBLQueryResultSet *results = [query execute:&error];
    for (CBLQueryResult *result in results) {
        // Get the result as a JSON string
        NSString *json = [result toJSON];

        // Pass the string to an API that takes JSON
        [self sendToWebService:json];
    }
    // end::query-access-json[]
}

// Stands for your own code that takes a JSON string
- (void) sendToWebService: (NSString *)json { }

- (void) dontTestQuerySyntaxAndAccessProps {
    NSError *error = nil;
    CBLDatabase *database = [[CBLDatabase alloc] initWithName:@"hotels" error:&error];
    // tag::query-syntax-props[]
    CBLCollection* collection = [database createCollectionWithName:@"hotels"
                                                             scope:nil
                                                             error:&error];

    CBLQuerySelectResult *id = [CBLQuerySelectResult expression:[CBLQueryMeta id]];

    CBLQuerySelectResult *type = [CBLQuerySelectResult property:@"type"];

    CBLQuerySelectResult *name = [CBLQuerySelectResult property:@"name"];

    CBLQuerySelectResult *city = [CBLQuerySelectResult property:@"city"];

    CBLQuery *query = [CBLQueryBuilder select:@[id, type, name, city]
                                         from:[CBLQueryDataSource collection:collection]]; // <.>
    // end::query-syntax-props[]

    // tag::query-access-props[]

    CBLQueryResultSet *results = [query execute:&error];

    for (CBLQueryResult *result in results) { // all results
        NSLog(@"id = %@", [result stringForKey:@"id"]);
        NSLog(@"name = %@", [result stringForKey:@"name"]);
        NSLog(@"type = %@", [result stringForKey:@"type"]);
        NSLog(@"city = %@", [result stringForKey:@"city"]);

    }

    // end::query-access-props[]
}

- (void) dontTestQuerySyntaxCount {
    
    NSInteger count = 0;
    CBLDatabase *database = self.database;
    // tag::query-syntax-count-only[]
    NSError *error = nil;
    CBLCollection *collection = [database createCollectionWithName:@"hotels" scope:nil error:&error];

    CBLQueryExpression *countExpression = [CBLQueryFunction count:[CBLQueryExpression all]];
    CBLQuerySelectResult *selectResult = [CBLQuerySelectResult expression:countExpression
                                                                       as:@"myCount"];

    CBLQuery *query = [CBLQueryBuilder select:@[selectResult]
                                         from:[CBLQueryDataSource collection:collection]]; // <.>

    // tag::query-access-count-only[]
    CBLQueryResultSet *results = [query execute:&error];

    for (CBLQueryResult *result in results) {
        count = [result integerForKey:@"myCount"]; // <.>

    } // end for

    // end::query-access-count-only[]

    // end::query-syntax-count-only[]
    NSLog(@"print to avoid warning %@ %ld", query, count);
}

- (void) dontTestQuerySyntaxID {
    NSError *error = nil;
    CBLDatabase *database = [[CBLDatabase alloc] initWithName:@"hotels" error:&error];
    // tag::query-syntax-id[]
    
    CBLCollection *collection = [database createCollectionWithName:@"hotels" scope:nil error:&error];

    CBLQuerySelectResult *selectResult = [CBLQuerySelectResult expression:[CBLQueryMeta id]];

    CBLQuery *query = [CBLQueryBuilder select:@[selectResult]
                                         from:[CBLQueryDataSource collection:collection]];

    // end::query-syntax-id[]
    NSLog(@"print to avoid warning %@", query);
}

- (void) dontTestQueryAccessID {
    CBLQuery *query;
    NSError *error = nil;
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-access-id[]

    CBLQueryResultSet *results = [query execute:&error];
    CBLDocument *doc = nil;
    NSString *docId = nil;
    for (CBLQueryResult *result in results) {
        docId = [result stringForKey:@"id"]; // <.>

        // Now you can get the document using its ID
        // for example using
        doc = [collection documentWithID:docId error:&error];

    }

    // end::query-access-id[]
    NSLog(@"doc.id = %@", doc.id);
}

- (void) dontTestQuerySyntaxPagination {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::query-syntax-pagination[]
    int offset = 0;
    int limit = 20;

    CBLQueryLimit *queryLimit = [CBLQueryLimit limit:[CBLQueryExpression integer:limit]
                                              offset:[CBLQueryExpression integer:offset]];
    CBLQuery *query = [CBLQueryBuilder select:@[[CBLQuerySelectResult all]]
                                         from:[CBLQueryDataSource collection:collection]
                                        where:nil
                                      groupBy:nil
                                       having:nil
                                      orderBy:nil
                                        limit:queryLimit];
    // end::query-syntax-pagination[]
    NSLog(@"print to avoid warning %@", query);
}

- (void) dontTestDocsOnly_QuerySyntaxN1QL {
    // Documentation Only query-syntax-n1ql
    NSError *error;

    // tag::query-syntax-n1ql[]
    NSString *queryString = @"SELECT * FROM _ WHERE type = \"hotel\""; // <.>

    CBLQuery *query = [self.database createQuery:queryString error: &error];

    CBLQueryResultSet *results = [query execute:&error];

    // end::query-syntax-n1ql[]
    NSLog(@"resultset.count = %lu", (unsigned long)results.allResults.count);
}

- (void) dontTestDocsOnly_QuerySyntaxN1QLParams {
    // Documentation Only query-syntax-n1ql-params
    NSError *error;

    // tag::query-syntax-n1ql-params[]
    NSString *queryString = [NSString stringWithFormat:@"SELECT * FROM _ WHERE type = $type"]; // <.>

    CBLQuery *query = [self.database createQuery:queryString error: &error];

    CBLQueryParameters *params = [[CBLQueryParameters alloc] init];
    [params setString:@"hotel" forName:@"type"]; // <.>
    query.parameters = params;

    CBLQueryResultSet *results =  [query execute:&error];

    // end::query-syntax-n1ql-params[]
    NSLog(@"resultset.count = %lu", (unsigned long)results.allResults.count);
}

#pragma mark - PEER-to-PEER

- (void) dontTestListenerSimple {
    NSError *error = nil;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::listener-simple[]
    CBLURLEndpointListenerConfiguration *endpointConfig = [[CBLURLEndpointListenerConfiguration alloc]
                                                   initWithCollections:[NSArray arrayWithObject:collection]]; // <.>

    endpointConfig.authenticator = [[CBLListenerPasswordAuthenticator alloc]
                                initWithBlock:^BOOL(NSString  *validUser, NSString  *validPassword) {
        return [self isValidCredentials:validUser password:validPassword];
    }]; // <.>

    self.listener = [[CBLURLEndpointListener alloc] initWithConfig:endpointConfig]; // <.>

    BOOL success = [self.listener startWithError:&error];
    if (!success) {
        NSLog(@"Cannot start the listener:%@", error);
    } // <.>

    // end::listener-simple[]
}

- (void) dontTestReplicatorSimple {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::replicator-simple[]
    NSURL *url = [NSURL URLWithString:@"ws://listener.com:55990/otherDB"];
    CBLURLEndpoint *endpoint = [[CBLURLEndpoint alloc] initWithURL:url]; // <.>

    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:endpoint]; // <.>
    [replConfig addCollection:collection config:nil];

    replConfig.authenticator = [[CBLBasicAuthenticator alloc] initWithUsername:@"valid.user"
                                                                  password:@"valid.password.string"]; // <.>


    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig]; // <.>

    [self.replicator start]; // <.>

    // end::replicator-simple[]
}

- (void) dontTestURLEndpointListenerConstructor {
    NSUInteger wssPort = 4985;
    NSUInteger wsPort = 4984;
    BOOL isTLS = NO;
    CBLCollection *collection = [self.database defaultCollection:nil];
    CBLListenerPasswordAuthenticator *auth = [[CBLListenerPasswordAuthenticator alloc]
                                              initWithBlock:^BOOL(NSString *username, NSString *password) {
        return YES;
    }];

    // tag::p2p-ws-api-urlendpointlistener-constructor[]
    CBLURLEndpointListenerConfiguration *endpointConfig = [[CBLURLEndpointListenerConfiguration alloc] initWithCollections:[NSArray arrayWithObject:collection]];
    endpointConfig.port = isTLS ? wssPort :wsPort;
    endpointConfig.disableTLS = !isTLS;
    endpointConfig.authenticator = auth;

    self.listener = [[CBLURLEndpointListener alloc] initWithConfig:endpointConfig]; // <1>
    // end::p2p-ws-api-urlendpointlistener-constructor[]
}

- (void) dontTestMyActivePeer {
    NSError *error = nil;
    self.database = [[CBLDatabase alloc] initWithName:@"database" error:&error];
    CBLCollection *collection = [self.database defaultCollection:nil];
    if (!self.database) {
        NSLog(@"Cannot open the database:%@", error);
    };

    // tag::p2p-act-rep-func[]
    // tag::p2p-act-rep-initialize[]
    // Set listener DB endpoint
    NSURL *url = [NSURL URLWithString:@"ws://listener.com:55990/otherDB"];
    CBLURLEndpoint *endpoint = [[CBLURLEndpoint alloc] initWithURL:url]; // <.>

    CBLCollectionConfiguration *collectionConfig = [[CBLCollectionConfiguration alloc] initWithCollection:collection];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc]
                                          initWithCollections:@[collectionConfig]
                                          target:endpoint]; // <.>

    // end::p2p-act-rep-initialize[]
    // tag::p2p-act-rep-config[]
    // tag::p2p-act-rep-config-type[]
    replConfig.replicatorType = kCBLReplicatorTypePush;

    // end::p2p-act-rep-config-type[]
    // tag::autopurge-override[]
    // set auto-purge behavior (here we override default)
    replConfig.enableAutoPurge = NO; // <.>

    // end::autopurge-override[]
    // tag::p2p-act-rep-config-cont[]
    replConfig.continuous = YES;

    // end::p2p-act-rep-config-cont[]
    // tag::p2p-act-rep-config-tls-full[]
    // tag::p2p-act-rep-config-self-cert[]
    // Configure Server Authentication
    // Here - expect and accept self-signed certs
    replConfig.acceptOnlySelfSignedServerCertificate = YES; // <.>

    // end::p2p-act-rep-config-self-cert[]
    // Configure Client Authentication
    // tag::p2p-act-rep-auth[]
    // Here set client to use basic authentication
    // Providing username and password credentials
    // If prompted for them by server
    replConfig.authenticator = [[CBLBasicAuthenticator alloc] initWithUsername:@"Our Username" password:@"Our Password"]; // <.>

    // end::p2p-act-rep-auth[]
    // end::p2p-act-rep-config-tls-full[]
    // tag::p2p-act-rep-config-conflict[]
    /* Optionally set custom conflict resolver call back NOTE: This is set per collection, not on the replicator. */
    collectionConfig.conflictResolver = [[LocalWinConflictResolver alloc] init]; // <.>

    // end::p2p-act-rep-config-conflict[]    //
    // end::p2p-act-rep-config[]
    // tag::p2p-act-rep-start-full[]
    // Apply configuration settings to the replicator
    self.replicator = [[CBLReplicator alloc] initWithConfig:replConfig]; // <.>

    // tag::p2p-act-rep-add-change-listener[]
    // tag::p2p-act-rep-add-change-listener-label[]
    // Optionally add a change listener <.>
    // end::p2p-act-rep-add-change-listener-label[]
    // Retain token for use in deletion
    id<CBLListenerToken> listenerToken = [self.replicator addChangeListener:^(CBLReplicatorChange *change) {
        // tag::p2p-act-rep-status[]
        if (change.status.activity == kCBLReplicatorStopped) {
            NSLog(@"Replication stopped");
        } else {
            NSLog(@"Status:%d", change.status.activity);
        };
        // end::p2p-act-rep-status[]
    }];
    // end::p2p-act-rep-add-change-listener[]
    // tag::p2p-act-rep-start[]
    // Run the replicator using the config settings
    [self.replicator start]; // <.>

    // end::p2p-act-rep-start[]
    // end::p2p-act-rep-start-full[]
    // end::p2p-act-rep-func[]

    NSLog(@"print to avoid warning %@", listenerToken);
}

- (void) dontTestReplicatorStop {
    id<CBLListenerToken> listenerToken;

    // tag::p2p-act-rep-stop[]
    // Remove the change listener
    [self.replicator removeChangeListenerWithToken:listenerToken];

    // Stop the replicator
    [self.replicator stop];
    // end::p2p-act-rep-stop[]

}

// Additional Snippets from above

- (void) dontTestReplicatorConfigCerts {
    CBLReplicatorConfiguration *config;
    SecCertificateRef cert = NULL;
    // tag::p2p-act-rep-config-cacert[]
    // Configure Server Security -- only accept CA Certs
    config.acceptOnlySelfSignedServerCertificate = NO; // <.>

    // end::p2p-act-rep-config-cacert[]


    // tag::p2p-act-rep-config-pinnedcert[]
    // Return the remote pinned cert (the listener's cert)
    config.pinnedServerCertificate = cert; // Get listener cert if pinned

    // end::p2p-act-rep-config-pinnedcert[]

}

// tag::p2p-act-rep-config-cacert-pinned-func[]
- (void) dontTestCACertPinned {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::p2p-act-rep-config-cacert-pinned[]
    NSURL *certURL = [[NSBundle mainBundle] URLForResource:@"cert" withExtension:@"cer"];
    NSData *data = [[NSData alloc] initWithContentsOfURL:certURL];
    SecCertificateRef certificate = SecCertificateCreateWithData(NULL, (__bridge CFDataRef)data);

    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"];
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [replConfig addCollection:collection config:nil];
    replConfig.pinnedServerCertificate = (SecCertificateRef)CFAutorelease(certificate);

    replConfig.acceptOnlySelfSignedServerCertificate=false;

  // end::p2p-act-rep-config-cacert-pinned[]

}
// end::p2p-act-rep-config-cacert-pinned-func[]

#pragma mark - Listener

- (void) dontTestListener {
    NSError *error = nil;
    CBLCollection *collection = [self.database defaultCollection:nil];

    // tag::listener-initialize[]
    // tag::listener-config-db[]
    // Initialize the listener config <.>
    CBLURLEndpointListenerConfiguration *endpointConfig = [[CBLURLEndpointListenerConfiguration alloc]
                                                   initWithCollections:[NSArray arrayWithObject:collection]];

    // end::listener-config-db[]
    // tag::listener-config-port[]
    endpointConfig.port =  55990; // <.>

    // end::listener-config-port[]
    // tag::listener-config-netw-iface[]
    endpointConfig.networkInterface = @"10.1.1.10"; // <.>

    // end::listener-config-netw-iface[]
    // tag::listener-config-delta-sync[]
    endpointConfig.enableDeltaSync = true; // <.>

    // end::listener-config-delta-sync[]
    // Configure server security
    // tag::listener-config-tls-enable[]
    endpointConfig.disableTLS  = false; // <.>

    // end::listener-config-tls-enable[]

    // tag::listener-config-tls-id-anon[]
    // Use an anonymous self-signed cert
    endpointConfig.tlsIdentity = nil; // <.>

    // end::listener-config-tls-id-anon[]
    // tag::listener-config-client-auth-pwd[]
    // Configure Client Security using an Authenticator
    // For example, Basic Authentication <.>
    endpointConfig.authenticator = [[CBLListenerPasswordAuthenticator alloc]
                            initWithBlock:^BOOL(NSString *username, NSString *password) {
        return [self isValidCredentials:username password:password];
    }];

    // end::listener-config-client-auth-pwd[]
    // tag::listener-start[]
    // tag::listener-init[]
    // Initialize the listener <.>
    self.listener = [[CBLURLEndpointListener alloc] initWithConfig:endpointConfig];

    // end::listener-init[]
    // start the listener <.>
    BOOL success = [self.listener startWithError:&error];
    if (!success) {
        NSLog(@"Cannot start the listener:%@", error);
    }

    // end::listener-start[]
    // end::listener-initialize[]

    // tag::listener-stop[]
    [self.listener stop];

    // end::listener-stop[]
}

- (void) dontTestListenerGetNetworkInterfaces {
    // tag::listener-get-network-interfaces[]
    struct ifaddrs *ifaddrs;
    getifaddrs(&ifaddrs);
    for (struct ifaddrs *ifa = ifaddrs; ifa != NULL; ifa = ifa->ifa_next) {
        NSLog(@"%@", [NSString stringWithUTF8String: ifa->ifa_name]);
        
        // do something with this `ifa`
    }
    
    freeifaddrs(ifaddrs);
    // end::listener-get-network-interfaces[]
}

- (void) dontTestListenerGetURLList {
    NSError *error = nil;
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::listener-get-url-list[]
    CBLURLEndpointListenerConfiguration *config = [[CBLURLEndpointListenerConfiguration alloc]
                                                   initWithCollections:[NSArray arrayWithObject:collection]];
    self.listener = [[CBLURLEndpointListener alloc] initWithConfig:config];

    [self.listener startWithError:&error];

    NSLog(@"%@", self.listener.urls);

    // end::listener-get-url-list[]
}

- (void) dontTestlistenerConfigClientAuth {
    CBLCollection *collection = [self.database defaultCollection:nil];
    CBLURLEndpointListenerConfiguration *config = [[CBLURLEndpointListenerConfiguration alloc]
                                                   initWithCollections:[NSArray arrayWithObject:collection]];
    // EXAMPLE 8
    // tag::listener-config-client-auth-root[]
    // Configure the client authenticator
    NSURL *certURL = [[NSBundle mainBundle] URLForResource:@"cert" withExtension:@"p12"]; // <.>
    NSData *data = [[NSData alloc] initWithContentsOfURL:certURL];
    SecCertificateRef rootCertRef = SecCertificateCreateWithData(NULL, (__bridge CFDataRef)data);

    config.authenticator = [[CBLListenerCertificateAuthenticator alloc]
                            initWithRootCerts:@[(id)CFBridgingRelease(rootCertRef)]];  // <.> <.>

    // end::listener-config-client-auth-root[]
}

- (void) dontTestListenerLocalDB {
    NSError *error = nil;
    SecCertificateRef cert = NULL;
    CBLCollection *collection = [self.database defaultCollection:nil];
    CBLURLEndpointListenerConfiguration *endpointConfig = [[CBLURLEndpointListenerConfiguration alloc]
                                                   initWithCollections:[NSArray arrayWithObject:collection]];
    // tag::listener-config-tls-full[]
    // Configure server authentication
    // tag::listener-config-tls-disable[]
    endpointConfig.disableTLS  = true; // <.>

    // end::listener-config-tls-disable[]

    // EXAMPLE 6
    // tag::listener-config-tls-id-full[]
    // tag::listener-config-tls-id-caCert[]
    // Use CA Cert
    // Create a TLSIdentity from a key-pair and
    // certificate in secure storage
    NSURL *certURL = [[NSBundle mainBundle] URLForResource:@"cert" withExtension:@"p12"]; // <.>

    NSData *data = [[NSData alloc] initWithContentsOfURL:certURL];
    CBLTLSIdentity *tlsIdentity = [CBLTLSIdentity importIdentityWithData:data
                                                                password:@"123"
                                                                   label:@"couchbase-docs-cert"
                                                                   error:&error]; // <.>

    endpointConfig.tlsIdentity = tlsIdentity; // <.>

    // end::listener-config-tls-id-caCert[]
    // tag::listener-config-tls-id-SelfSigned[]
    // Use a self-signed certificate
    NSDictionary *attrs = @{ kCBLCertAttrCommonName:@"Couchbase Inc" }; // <.>

    tlsIdentity = [CBLTLSIdentity createIdentityForServer:YES /* isServer */
                                               attributes:attrs
                                               expiration:[NSDate dateWithTimeIntervalSinceNow:86400]
                                                    label:@"couchbase-docs-cert"
                                                    error:&error]; // <.>

    // end::listener-config-tls-id-SelfSigned[]
    // tag::listener-config-tls-id-set[]
    // set the TLS Identity
    endpointConfig.tlsIdentity = tlsIdentity; // <.>

    // end::listener-config-tls-id-set[]
    // end::listener-config-tls-id-full[]
    // end::listener-config-tls-full[]


    // tag::listener-config-client-auth-lambda[]
    // Authenticate self-signed cert
    // using application logic
    CBLListenerCertificateAuthenticator *authenticator = [[CBLListenerCertificateAuthenticator alloc]
                                                          initWithBlock:^BOOL(NSArray *certs) {
        return [self isValidCertificates:certs];
    }];  // <.>

    endpointConfig.authenticator = authenticator; // <.>

    // end::listener-config-client-auth-lambda[]


    // tag::xlistener-config-tls-disable[]
    endpointConfig.disableTLS  = YES;

    // end::xlistener-config-tls-disable[]

    // tag::listener-config-tls-id-nil[]
    endpointConfig.tlsIdentity = nil;

    // end::listener-config-tls-id-nil[]


    // tag::old-listener-config-delta-sync[]
    endpointConfig.enableDeltaSync = YES;

    // end::old-listener-config-delta-sync[]


    // tag::listener-status-check[]
    NSUInteger totalConnections = self.listener.status.connectionCount;
    NSUInteger activeConnections = self.listener.status.activeConnectionCount;

    // end::listener-status-check[]
    NSLog(@"Connection status = %lu/%lu", activeConnections,totalConnections);


    // tag::old-listener-config-client-auth-root[]
    // cert is a pre-populated object of type:SecCertificate representing a certificate
    CFDataRef rootCertData = SecCertificateCopyData(cert);
    CFAutorelease(rootCertData);
    SecCertificateRef rootCert = SecCertificateCreateWithData(NULL, rootCertData);

    // Listener:
    endpointConfig.authenticator = [[CBLListenerCertificateAuthenticator alloc]
                            initWithRootCerts:@[(id)CFBridgingRelease(rootCert)]];

    // end::old-listener-config-client-auth-root[]

    // tag::listener-config-client-auth-self-signed[]
    endpointConfig.authenticator = [[CBLListenerCertificateAuthenticator alloc] initWithBlock:^BOOL(NSArray *certs) {
        return [self isValidCertificates:certs];
    }];

    // end::listener-config-client-auth-self-signed[]
}

#pragma mark - JSON API

- (void) dontTestToJSONBlob {
    CBLCollection *collection = [self.database defaultCollection:nil];
    NSError *error;
    // Example 2. Using Blobs
    // tag::tojson-blob[]

    CBLDocument *doc = [collection documentWithID:@"doc-1000" error:&error];
    CBLBlob *blob = [doc blobForKey:@"avatar"];
    NSString *json = [blob toJSON];
    NSLog(@"json string is %@", json);

    // end::tojson-blob[]
}

- (void) dontTestDictionaryAsJSON {
    NSError *error = nil;
    // Example 6. Dictionaries as JSON strings
    // tag::tojson-dictionary[]
    NSString *json = @"{\"id\":\"1002\",\"type\":\"hotel\",\"name\":\"Hotel Ned\","
    "\"city\":\"Balmain\",\"country\":\"Australia\",\"description\":\"Undefined description for Hotel Ned\"}";
    
    
    CBLMutableDictionary *dict = [[CBLMutableDictionary alloc] initWithJSON:json
                                                                      error:&error];
    
    NSString *name = [dict stringForKey:@"name"];
    
    for (NSString *key in dict) {
        NSLog(@"%@ %@", key, [dict valueForKey:key]);
    }
    
    // end::tojson-dictionary[]
    NSLog(@"%@", name);
}

- (void) dontTestToJSONDocument {
    CBLCollection *collection = [self.database defaultCollection:nil];
    NSError *error;
    // Example 7. Documents as JSON strings
    // tag::tojson-document[]

    CBLDocument *doc = [collection documentWithID:@"doc-1000" error:&error];
    NSString *json = [doc toJSON];
    NSLog(@"json %@", json);

    // end::tojson-document[]
}

- (void) dontTestJSONAsArray {
    NSError *error = nil;
    // tag::tojson-array[]
    NSString *json = @"[\"1000\",\"1001\",\"1002\",\"1003\"]";

    CBLMutableArray *array = [[CBLMutableArray alloc] initWithJSON:json error:&error];

    for (NSString *item in array) {
        NSLog(@"%@", item);
    }

    // end::tojson-array[]
}

#pragma mark - SGW
- (void) dontTestSGWActiveReplicatorInitialize {
    CBLCollection *collection = [self.database defaultCollection:nil];
    // tag::sgw-act-rep-initialize[]
    // Set listener DB endpoint
    NSURL *url = [NSURL URLWithString:@"ws://10.0.2.2.com:55990/travel-sample"];
    CBLURLEndpoint *listener = [[CBLURLEndpoint alloc] initWithURL:url];

    CBLCollectionConfiguration *collectionConfig = [[CBLCollectionConfiguration alloc] initWithCollection:collection];
    CBLReplicatorConfiguration *config = [[CBLReplicatorConfiguration alloc]
                                          initWithCollections:@[collectionConfig]
                                          target:listener]; // <.>

    // end::sgw-act-rep-initialize[]
    // END -- snippets --
    NSLog(@"print to aviod warning %@", config.description);
}

- (void) dontTestConfigureCollections {
    NSError *error = nil;
    NSURL *url = [NSURL URLWithString:@"ws://10.0.2.2:4984/travel-sample"];
    CBLURLEndpoint *targetEndpoint = [[CBLURLEndpoint alloc] initWithURL:url];

    // tag::configure-collections[]
    // Create the collections, or get them if they already exist
    CBLCollection *hotels = [self.database createCollectionWithName:@"hotels"
                                                              scope:@"travel" error:&error];
    CBLCollection *bookings = [self.database createCollectionWithName:@"bookings"
                                                                scope:@"travel" error:&error];

    // Sync all the hotels
    CBLCollectionConfiguration *hotelsConfig =
        [[CBLCollectionConfiguration alloc] initWithCollection:hotels];

    // Sync the bookings, but do not push drafts
    CBLCollectionConfiguration *bookingsConfig =
        [[CBLCollectionConfiguration alloc] initWithCollection:bookings];
    bookingsConfig.pushFilter = ^BOOL(CBLDocument *document, CBLDocumentFlags flags) {
        return ![[document stringForKey:@"status"] isEqualToString:@"draft"];
    };

    CBLReplicatorConfiguration *config = [[CBLReplicatorConfiguration alloc]
                                          initWithCollections:@[hotelsConfig, bookingsConfig]
                                          target:targetEndpoint];
    // end::configure-collections[]
    NSLog(@"%@", config.description);
}

- (void) dontTestAPIChanges3_0 {
    CBLCollection *collection = [self.database defaultCollection:nil];
    NSURL *url = [NSURL URLWithString:@"ws://10.0.2.2.com:55990/travel-sample"];
    CBLURLEndpoint *listener = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *config = [[CBLReplicatorConfiguration alloc] initWithTarget:listener];
    [config addCollection:collection config:nil];
    CBLReplicator* replicator = [[CBLReplicator alloc] initWithConfig: config];
    CBLDatabase* testdb = self.database;
    NSError* error = nil;
    
    // ---------------
    // REMOVED APIs
    /* commented due to compilation error.
    // tag::alt-api-change-resetcheckpoint
    '[replicator startWithReset:];'
    // end::alt-api-change-resetcheckpoint
     */
    
    /* commented due to compilation error.
    // tag::before-api-change-resetcheckpoint
    
    [replicator resetCheckpoint];
    [replicator start];
    
     // end::before-api-change-resetcheckpoint
     */
    
    // tag::after-api-change-resetcheckpoint
    [replicator startWithReset: YES];
    // end::after-api-change-resetcheckpoint
    
    
    /* commented due to compilation error.
    // tag::alt-api-change-log
    'CBLDatabase.log.console'
    // end::alt-api-change-log
     */
    
    /* commented due to compilation error.
    // tag::before-api-change-log
    [CBLDatabase setLogLevel:kCBLLogLevelVerbose domain: kCBLLogDomainAll];
    // end::before-api-change-log
     */
    
    // tag::after-api-change-log
    CBLDatabase.log.console.level = kCBLLogLevelVerbose;
    CBLDatabase.log.console.domains = kCBLLogDomainAll;
    // end::after-api-change-log
    
    
    /* commented due to compilation error.
    // tag::alt-api-change-db-compact
    '[db performMaintenance:error:]'
    // end::alt-api-change-db-compact
     */
    
    /* commented due to compilation error.
    // tag::before-api-change-db-compact
    [testdb compact: &error];
    // end::before-api-change-db-compact
     */
    
    // tag::after-api-change-db-compact
    [testdb performMaintenance:kCBLMaintenanceTypeCompact error:&error];
    // end::after-api-change-db-compact
    
    // ---------------
    // DEPRECATED APIs
    /* commented due to compilation error.
    // tag::alt-api-change-match
    '[CBLQueryFullTextFunction matchWithIndexName: query:]'
    // end::alt-api-change-match
     */
    
    CBLQuery* q;
    // tag::before-api-change-match
    CBLQueryFullTextExpression* index = [CBLQueryFullTextExpression indexWithName: @"indexName"];
    q = [CBLQueryBuilder select: @[[CBLQuerySelectResult expression: [CBLQueryMeta id]]]
                           from: [CBLQueryDataSource database: self.database]
                          where: [index match: @"'queryString'"]];
    // end::before-api-change-match
    
    // tag::after-api-change-match
    q = [CBLQueryBuilder select: @[[CBLQuerySelectResult expression: [CBLQueryMeta id]]]
                           from: [CBLQueryDataSource collection: collection]
                          where: [CBLQueryFullTextFunction matchWithIndexName: @"indexName"
                                                                        query: @"'queryString'"]];
    // end::after-api-change-match
    NSLog(@"to avoid warning: %@", q);
    
    CBLQueryExpression* exp;
    // tag::alt-api-change-isNullOrMissing
    [exp isValued];
    [exp isNotValued];
    // end::alt-api-change-isNullOrMissing
    
    CBLQuery* q2;
    // tag::before-api-change-isNullOrMissing
    q = [CBLQueryBuilder select: @[[CBLQuerySelectResult expression: [CBLQueryMeta id]]]
                           from: [CBLQueryDataSource database: self.database]
                          where: [[CBLQueryExpression property: @"missingProp"] isNullOrMissing]];
    
    q2 = [CBLQueryBuilder select: @[[CBLQuerySelectResult expression: [CBLQueryMeta id]]]
                            from: [CBLQueryDataSource database: self.database]
                           where: [[CBLQueryExpression property: @"notMissingProp"] notNullOrMissing]];
    // end::before-api-change-isNullOrMissing
    
    // tag::after-api-change-isNullOrMissing
    q = [CBLQueryBuilder select: @[[CBLQuerySelectResult expression: [CBLQueryMeta id]]]
                           from: [CBLQueryDataSource collection: collection]
                          where: [[CBLQueryExpression property: @"missingProp"] isNotValued]];
    
    q2 = [CBLQueryBuilder select: @[[CBLQuerySelectResult expression: [CBLQueryMeta id]]]
                            from: [CBLQueryDataSource collection: collection]
                           where: [[CBLQueryExpression property: @"notMissingProp"] isValued]];
    // end::after-api-change-isNullOrMissing
    
    // UPDATED SECTION
    CBLQueryExpression* p = [CBLQueryExpression property: @"number"];
    
    /* commented due to build error
    // tag::before-api-change-atan2
    q = [CBLQueryBuilder select: @[[CBLQuerySelectResult expression: [CBLQueryFunction atan2: p y: [CBLQueryExpression integer: 90]]]]
                           from: [CBLQueryDataSource database: self.database]];
    // end::before-api-change-atan2
     */
    
    // tag::after-api-change-atan2
    q = [CBLQueryBuilder select: @[[CBLQuerySelectResult expression: [CBLQueryFunction atan2: [CBLQueryExpression integer: 90] x: p]]]
                           from: [CBLQueryDataSource collection:collection]];
    // end::after-api-change-atan2
}

- (void) dontTestManageCollection {
    CBLDatabase* database = self.database;
    // tag::scopes-manage-create-collection[]
    NSError* error = nil;
    CBLCollection* collection = [database createCollectionWithName:@"myCollectionName"
                                                             scope:@"myScopeName"
                                                             error:&error];
    // end::scopes-manage-create-collection[]
    
    // tag::scopes-manage-index-collection[]
    CBLFullTextIndexConfiguration* config = [[CBLFullTextIndexConfiguration alloc]
                                             initWithExpression: @[@"overview"]
                                             ignoreAccents: NO
                                             language: nil];

    [collection createIndexWithName: @"overviewFTSIndex" config:config error: &error];
    // end::scopes-manage-index-collection[]
    
    // tag::scopes-manage-list[]
    NSArray* scopes = [database scopes: &error];
    NSArray* collections = [database collections:@"myScopeName" error:&error];
    NSLog(@"I have %d scopes and %d collections", (int)scopes.count, (int)collections.count);
    // end::scopes-manage-list[]

    // tag::scopes-manage-change-listener[]
    id<CBLListenerToken> token = [collection addChangeListener:^(CBLCollectionChange *change) {
        for (NSString *docID in change.documentIDs) {
            NSLog(@"Changed in %@: %@", change.collection.name, docID);
        }
    }];

    // When you no longer need the changes
    [token remove];
    // end::scopes-manage-change-listener[]
    
    // tag::scopes-manage-drop-collection[]
    BOOL success = [database deleteCollectionWithName:@"myCollectionName"
                                                scope:@"myScopeName"
                                                error:&error];
    if (!success) {
        NSLog(@"Failed to delete the collection %@", error);
    }
    // end::scopes-manage-drop-collection[]
}

@end

#pragma mark -

// Singleton Pattern
// <doc>
@interface DataManager :NSObject

@property (nonatomic, readonly) CBLDatabase *database;

+ (id)sharedInstance;

@end

@implementation DataManager

@synthesize database=_database;

+ (id)sharedInstance {
    static DataManager *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (id)init {
    if (self = [super init]) {
        NSError *error;
        _database = [[CBLDatabase alloc] initWithName:@"dbname" error:&error];
        if (!_database) {
            NSLog(@"Cannot open the database:%@", error);
            return nil;
        }
    }
    return self;
}

@end
// <doc>

// Peer-to-Peer Sample

/* ----------------------------------------------------------- */
/* ---------------------  ACTIVE SIDE  ----------------------- */
/* ---------------  stubs for documentation  ----------------- */
/* ----------------------------------------------------------- */
@interface ActivePeer:NSObject <CBLMessageEndpointDelegate>

@end

@interface ActivePeerConnection:NSObject <CBLMessageEndpointConnection>
- (void)disconnect;
- (void)receive:(NSData*)data;
@end

@implementation ActivePeer

- (instancetype) init {
    self = [super init];
    if (self) {
        NSError *error = nil;
        // tag::message-endpoint[]
        CBLDatabase *database = [[CBLDatabase alloc] initWithName:@"dbname" error:&error];
        CBLCollection *collection = [database defaultCollection:&error];

        // The delegate must implement the `CBLMessageEndpointDelegate` protocol.
        NSString *id = @"";
        CBLMessageEndpoint *endpoint = [[CBLMessageEndpoint alloc] initWithUID:@"UID:123"
                                                                        target:id
                                                                  protocolType:kCBLProtocolTypeMessageStream
                                                                      delegate:self];
        // end::message-endpoint[]

        // tag::message-endpoint-replicator[]
        CBLReplicatorConfiguration *replConfig = [[CBLReplicatorConfiguration alloc]
                                              initWithTarget:endpoint];
        [replConfig addCollection:collection config:nil];
        

        // Create the replicator object.
        CBLReplicator *replicator = [[CBLReplicator alloc] initWithConfig:replConfig];
        [replicator start];
        // end::message-endpoint-replicator[]
    }
    return self;
}

// tag::create-connection[]
- (id<CBLMessageEndpointConnection>)createConnectionForEndpoint:(CBLMessageEndpoint *)endpoint {
    return [[ActivePeerConnection alloc] init];
}
// end::create-connection[]

@end


@implementation ActivePeerConnection {
    id <CBLReplicatorConnection> _replicatorConnection;
}

- (void)disconnect {
    // tag::active-replicator-close[]
    [_replicatorConnection close:nil];
    // end::active-replicator-close[]
}

// tag::active-peer-open[]
/* implementation of CBLMessageEndpointConnection */
- (void)open:(nonnull id<CBLReplicatorConnection>)connection completion:(nonnull void (^)(BOOL, CBLMessagingError  *_Nullable))completion {
    _replicatorConnection = connection;
    completion(YES, nil);
}
// end::active-peer-open[]

// tag::active-peer-send[]
/* implementation of CBLMessageEndpointConnection */
- (void)send:(nonnull CBLMessage *)message completion:(nonnull void (^)(BOOL, CBLMessagingError  *_Nullable))completion {
    NSData *data = [message toData];
    NSLog(@"%@", data);
    /* send the data to the other peer */
    /* ... */
    /* call the completion handler once the message is sent */
    completion(YES, nil);
}
// end::active-peer-send[]

- (void)receive:(NSData*)data {
    // tag::active-peer-receive[]
    CBLMessage *message = [CBLMessage fromData:data];
    [_replicatorConnection receive:message];
    // end::active-peer-receive[]
}

// tag::active-peer-close[]
/* implementation of CBLMessageEndpointConnection */
- (void)close:(nullable NSError *)error completion:(nonnull void (^)(void))completion {
    /* disconnect with communications framework */
    /* ... */
    /* call completion handler */
    completion();
}
// end::active-peer-close[]

@end

/* ----------------------------------------------------------- */
/* ---------------------  PASSIVE SIDE  ---------------------- */
/* ---------------  stubs for documentation  ----------------- */
/* ----------------------------------------------------------- */
@interface PassivePeerConnection:NSObject <CBLMessageEndpointConnection>
- (void)startListener;
- (void)stopListener;
- (void)disconnect;
- (void)receive:(NSData*)data;
@end

@implementation PassivePeerConnection {
    CBLMessageEndpointListener *_messageEndpointListener;
    id <CBLReplicatorConnection> _replicatorConnection;
}

- (void)startListener {
    NSError *error = nil;
    // tag::listener[]
    CBLDatabase *database = [[CBLDatabase alloc] initWithName:@"mydb" error:&error];

    CBLMessageEndpointListenerConfiguration *config =
    [[CBLMessageEndpointListenerConfiguration alloc] initWithCollections:[NSArray arrayWithObject:[database defaultCollection:&error]]
                                                         protocolType:kCBLProtocolTypeMessageStream];
    _messageEndpointListener = [[CBLMessageEndpointListener alloc] initWithConfig:config];
    // end::listener[]
}

- (void)stopListener {
    // tag::passive-stop-listener[]
    [_messageEndpointListener closeAll];
    // end::passive-stop-listener[]
}

- (void)acceptConnection {
    // tag::advertizer-accept[]
    PassivePeerConnection *connection = [[PassivePeerConnection alloc] init]; /* implements CBLMessageEndpointConnection */
    [_messageEndpointListener accept:connection];
    // end::advertizer-accept[]
}

- (void)disconnect {
    // tag::passive-replicator-close[]
    [_replicatorConnection close:nil];
    // end::passive-replicator-close[]
}

// tag::passive-peer-open[]
/* implementation of CBLMessageEndpointConnection */
- (void)open:(nonnull id<CBLReplicatorConnection>)connection completion:(nonnull void (^)(BOOL, CBLMessagingError *_Nullable))completion {
    _replicatorConnection = connection;
    completion(YES, nil);
}
// end::passive-peer-open[]

// tag::passive-peer-send[]
/* implementation of CBLMessageEndpointConnection */
- (void)send:(nonnull CBLMessage *)message completion:(nonnull void (^)(BOOL, CBLMessagingError *_Nullable))completion {
    NSData *data = [message toData];
    NSLog(@"%@", data);
    /* send the data to the other peer */
    /* ... */
    /* call the completion handler once the message is sent */
    completion(YES, nil);
}
// end::passive-peer-send[]

- (void)receive:(NSData*)data {
    // tag::passive-peer-receive[]
    CBLMessage *message = [CBLMessage fromData:data];
    [_replicatorConnection receive:message];
    // end::passive-peer-receive[]
}

// tag::passive-peer-close[]
/* implementation of CBLMessageEndpointConnection */
- (void)close:(nullable NSError *)error completion:(nonnull void (^)(void))completion {
    /* disconnect with communications framework */
    /* ... */
    /* call completion handler */
    completion();
}
// end::passive-peer-close[]
@end

#pragma mark - TLS Manage Functions

// tag::p2p-tlsid-manage-func[]
//
//  cMyGetCert.swift
//  doco-sync
//
//  Created by Ian Bridge on 20/06/2020.
//  Copyright © 2020 Couchbase Inc. All rights reserved.
//

// tag::p2p-tlsid-manage-func[]
@interface MyGetCert1 :NSObject

- (CBLTLSIdentity*) fMyGetCert;

@end

@implementation MyGetCert1

- (CBLTLSIdentity*) fMyGetCert {
    NSError *error = nil;
    CBLReplicatorConfiguration *config;
    // tag::p2p-tlsid-tlsidentity-with-label[]
    // tag::p2p-tlsid-check-keychain[]
    // Check if Id exists in keychain and if so, use it
    CBLTLSIdentity *identity = [CBLTLSIdentity identityWithLabel:@"doco-sync-server" error:&error]; // <.>

    // end::p2p-tlsid-check-keychain[]
    config.authenticator = [[CBLClientCertificateAuthenticator alloc] initWithIdentity:identity]; // <.>

    // end::p2p-tlsid-tlsidentity-with-label[]

    // tag::p2p-tlsid-check-bundled[]
    // CREATE IDENTITY FROM BUNDLED RESOURCE IF FOUND

    // Check for a resource bundle with required label to generate identity from
    // return nil identify if not found
    NSString *path = [[NSBundle mainBundle] pathForResource:@"doco-sync-server" ofType:@"p12"];
    NSData *data = [NSData dataWithContentsOfFile:path
                                              options:0
                                                error:&error];
    if (!data)
        return nil;

    // end::p2p-tlsid-check-bundled[]

    // tag::p2p-tlsid-import-from-bundled[]
    // Use SecPKCS12Import to import the contents (identities and certificates)
    // of the required resource bundle (PKCS #12 formatted blob).
    //
    // Set passphrase using kSecImportExportPassphrase.
    // This passphrase should correspond to what was specified when .p12 file was created
    CFArrayRef result = NULL;
    NSDictionary *options = @{ (id)kSecImportExportPassphrase:@"couchbase" };
    OSStatus status = SecPKCS12Import((__bridge CFDataRef)data, (__bridge CFDictionaryRef)options, &result);
    if (status != errSecSuccess) {
        NSLog(@"Failed to import data from provided with error :%d ", (int)status);
        return nil;
    }

    NSArray *importedItems = (NSArray*)CFBridgingRelease(result);
    NSDictionary *item = importedItems[0];

    // Get SecIdentityRef representing the item's id
    SecIdentityRef identityRef = (__bridge SecIdentityRef) item[(id)kSecImportItemIdentity];

    // Get Id's Private Key, return nil id if fails
    SecKeyRef privateKey;
    status = SecIdentityCopyPrivateKey(identityRef, &privateKey);
    if (status != errSecSuccess) {
        NSLog(@"Failed to import private key from provided with error :%d ", (int)status);
        return nil;
    }
    CFAutorelease(privateKey);

    // Get all relevant certs [SecCertificate] from the ID's cert chain using kSecImportItemCertChain
    NSArray *certChain = item[(id)kSecImportItemCertChain];

    // Return nil Id if errors in key or cert chain at this stage
    if (!certChain || !privateKey)
        return nil;

    // end::p2p-tlsid-import-from-bundled[]
    
    // tag::p2p-tlsid-store-in-keychain[]
    // STORE THE IDENTITY AND ITS CERT CHAIN IN THE KEYCHAIN
#ifdef TARGET_OS_IPHONE
    // For iOS, need to save the identity into the KeyChain.
    // Save or Update identity with a label so that it could be cleaned up easily
    // Store Private Key in Keychain
    NSDictionary *params = @{
        (id)kSecClass           : (id)kSecClassKey,
        (id)kSecAttrKeyType     : (id)kSecAttrKeyTypeRSA,
        (id)kSecAttrKeyClass    : (id)kSecAttrKeyClassPrivate,
        (id)kSecValueRef        : (__bridge id)privateKey,
    };
    
    status = SecItemAdd((CFDictionaryRef)params, nil);
    if (status != errSecSuccess) {
        NSLog(@"Unable to store private key");
        return nil;
    }
    // Store all Certs for Id in Keychain:
    int i = 0;
    for (id cert in certChain) {
        params = @{
            (id)kSecClass           : (id)kSecClassCertificate,
            (id)kSecValueRef        : cert,
            (id)kSecAttrLabel       : @"doco-sync-server",
        };
        status = SecItemAdd((CFDictionaryRef)params, nil);
        if (status != errSecSuccess) {
            NSLog(@"Unable to store certs");
            return nil;
        }
        i = i+1;
    }
#else
    NSDictionary* query = @{
        (id)kSecClass           : (id)kSecClassCertificate,
        (id)kSecValueRef        : certChain[0],
    };
    
    NSDictionary* update = @{
        (id)kSecClass           : (id)kSecClassCertificate,
        (id)kSecValueRef        : certChain[0],
        (id)kSecAttrLabel       : @"doco-sync-server",
    };

    status = SecItemUpdate((CFDictionaryRef)query, (CFDictionaryRef)update);
    if (status != errSecSuccess) {
        NSLog(@"Unable to update certs");
        return nil;
    }
#endif
    // end::p2p-tlsid-store-in-keychain[]

    // tag::p2p-tlsid-return-id-from-keychain[]
    // RETURN A TLSIDENTITY FROM THE KEYCHAIN FOR USE IN CONFIGURING TLS COMMUNICATION
    return [CBLTLSIdentity identityWithIdentity:identityRef
                                          certs:@[certChain[1]]
                                          error:&error];
    // end::p2p-tlsid-return-id-from-keychain[]
}

- (void) dontTestDeleteTLSIdentityFromKeychain {
    NSError *error;
    // tag::p2p-tlsid-delete-id-from-keychain[]

    [CBLTLSIdentity deleteIdentityWithLabel:@"doco-sync-server-1" error:&error];

    // end::p2p-tlsid-delete-id-from-keychain[]
}

@end
// end::p2p-tlsid-manage-func[]

#pragma mark - For replications

// BEGIN -- snippets --
//    Purpose -- code samples for use in replication topic

// tag::sgw-repl-pull[]
@interface MyClass :NSObject
@property (nonatomic) CBLDatabase *database;
@property (nonatomic) CBLReplicator *replicator; // <1>
@end

@implementation MyClass
@synthesize database=_database;
@synthesize replicator=_replicator;

- (void) startReplication {
    NSError *error;
    NSURL *url = [NSURL URLWithString:@"ws://localhost:4984/db"]; // <2>
    CBLURLEndpoint *target = [[CBLURLEndpoint alloc] initWithURL:url];
    CBLReplicatorConfiguration *config = [[CBLReplicatorConfiguration alloc] initWithTarget:target];
    [config addCollection:[self.database defaultCollection:&error] config:nil];
    config.replicatorType = kCBLReplicatorTypePull;
    _replicator = [[CBLReplicator alloc] initWithConfig:config];
    [_replicator start];
}
@end

// end::sgw-repl-pull[]

/*
// tag::sgw-repl-pull-callouts[]
<1> A replication is an asynchronous operation.
To keep a reference to the `replicator` object, you can set it as an instance property.
<2> The URL scheme for remote database URLs has changed in Couchbase Lite 2.0.
You should now use `ws:`, or `wss:` for SSL/TLS connections.


// end::sgw-repl-pull-callouts[]
 */
