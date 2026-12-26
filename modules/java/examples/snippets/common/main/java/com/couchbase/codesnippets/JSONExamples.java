//
// Copyright (c) 2021 Couchbase, Inc All rights reserved.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
// http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
//
package com.couchbase.codesnippets;

import java.util.Map;

import org.json.JSONException;
import org.json.JSONObject;

import com.couchbase.lite.Array;
import com.couchbase.lite.Blob;
import com.couchbase.lite.Collection;
import com.couchbase.lite.CouchbaseLiteException;
import com.couchbase.lite.DataSource;
import com.couchbase.lite.Database;
import com.couchbase.lite.Dictionary;
import com.couchbase.lite.Meta;
import com.couchbase.lite.MutableArray;
import com.couchbase.lite.MutableDictionary;
import com.couchbase.lite.MutableDocument;
import com.couchbase.lite.Query;
import com.couchbase.lite.QueryBuilder;
import com.couchbase.lite.Result;
import com.couchbase.lite.ResultSet;
import com.couchbase.lite.SelectResult;


@SuppressWarnings({"unused", "ConstantConditions"})
public class JSONExamples {
    public void jsonArrayExample(Collection collection) throws CouchbaseLiteException {
        // tag::tojson-array[]
        // github tag=tojson-array
        final String json = "[{\"id\":\"1000\",\"type\":\"hotel\",\"name\":\"Hotel Ted\"},"
            + "{\"id\":\"1002\",\"type\":\"hotel\",\"name\":\"Hotel Ned\","
            + "\"features\":[\"Cable TV\",\"Toaster\",\"Microwave\"]}]";

        final MutableArray mArray = new MutableArray(json); // <.>

        for (int i = 0; i < mArray.count(); i++) { // <.>
            final Dictionary dict = mArray.getDictionary(i);
            System.out.println(dict.getString("name"));
            collection.save(new MutableDocument(dict.getString("id"), dict.toMap()));
        }

        final Array features = collection.getDocument("1002").getArray("features");
        for (Object feature: features.toList()) { System.out.println(feature.toString()); }
        System.out.println(features.toJSON()); // <.>
        // end::tojson-array[]
    }

    public void jsonBlobExample(Collection collection) throws CouchbaseLiteException {
        // tag::tojson-blob[]
        // github tag=tojson-blob
        final Map<String, ?> thisBlob = collection.getDocument("thisdoc-id").toMap();
        if (!Blob.isBlob(thisBlob)) { return; }

        final String blobType = thisBlob.get("content_type").toString();
        final Number blobLength = (Number) thisBlob.get("length");
        // end::tojson-blob[]
    }

    public void jsonDictionaryExample(Database db) {
        // tag::tojson-dictionary[]
        // github tag=tojson-dictionary
        final String json = "{\"id\":\"1002\",\"type\":\"hotel\",\"name\":\"Hotel Ned\","
            + "\"city\":\"Balmain\",\"country\":\"Australia\"}";

        final MutableDictionary mDict = new MutableDictionary(json); // <.>
        System.out.println(mDict.toString());

        System.out.println("Details for: " + mDict.getString("name"));
        for (String key: mDict.getKeys()) {
            System.out.println(key + " => " + mDict.getValue(key));
        }
        // end::tojson-dictionary[]
    }

    public void jsonDocumentExample(Database database, Collection collection) throws CouchbaseLiteException {
        // tag::tojson-document[]
        // github tag=tojson-document
        // Copy the documents to a second collection
        final Collection hotelCopies = database.createCollection("hotelCopies");

        final Query listQuery = QueryBuilder
            .select(SelectResult.expression(Meta.id).as("metaId"))
            .from(DataSource.collection(collection));

        try (ResultSet results = listQuery.execute()) {
            for (Result row: results) {
                final String thisId = row.getString("metaId");

                final String json = collection.getDocument(thisId).toJSON(); // <.>
                System.out.println("JSON String = " + json);

                final MutableDocument hotelFromJSON = new MutableDocument(thisId, json); // <.>

                hotelCopies.save(hotelFromJSON);

                for (Map.Entry<String, Object> entry: hotelCopies.getDocument(thisId).toMap().entrySet()) {
                    System.out.println(entry.getKey() + " => " + entry.getValue()); // <.>
                }
            }
        }
        // end::tojson-document[]
    }

    public void jsonQueryExample(Query query) throws CouchbaseLiteException, JSONException {
        try (ResultSet results = query.execute()) {
            for (Result row: results) {

                // get the result into a JSON String
                final String jsonString = row.toJSON();

                final JSONObject thisJsonObj = new JSONObject(jsonString);

                // Use Json Object to populate Native object
                // Use Codable class to unpack JSON data to native object
                final Hotel thisHotel = new Hotel(
                    "this hotel",
                    "Ghana, West Africa",
                    thisJsonObj.getString("city"),
                    thisJsonObj.getString("name"),
                    thisJsonObj.getString("type"),
                    thisJsonObj.getString("id"));
            }
        }
    }
}

