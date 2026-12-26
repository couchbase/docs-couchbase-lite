//
// Copyright (c) 2026 Couchbase, Inc All rights reserved.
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

// tag::hotel-example[]
import com.couchbase.lite.Collection;
import com.couchbase.lite.CouchbaseLite;
import com.couchbase.lite.CouchbaseLiteException;
import com.couchbase.lite.Database;
import com.couchbase.lite.Document;
import com.couchbase.lite.MutableArray;
import com.couchbase.lite.MutableDictionary;
import com.couchbase.lite.MutableDocument;

public class HotelExample {
    public static void main(String[] args) throws CouchbaseLiteException {
        // Initialize Couchbase Lite, once, before any other call
        CouchbaseLite.init();

        // Open the database and the collection, and create them if they do not exist
        Database database = new Database("getting-started");
        Collection collection = database.createCollection("myCollection");

        // Create the document
        MutableDocument mutableDoc = new MutableDocument();

        // Create a dictionary
        MutableDictionary address = new MutableDictionary();
        address.setString("street", "1 Main st.");
        address.setString("city", "San Francisco");
        address.setString("state", "CA");
        address.setString("country", "USA");
        address.setString("code", "90210");

        // Create an array
        MutableArray phones = new MutableArray();
        phones.addString("650-000-0000");
        phones.addString("650-000-0001");

        // Populate the document
        mutableDoc.setString("type", "hotel");
        mutableDoc.setString("name", "Hotel Java Mo");
        mutableDoc.setFloat("room_rate", 121.75F);
        mutableDoc.setDictionary("address", address);
        mutableDoc.setArray("phones", phones);

        // Save the document
        collection.save(mutableDoc);

        // Read the document back
        Document hotel = collection.getDocument(mutableDoc.getId());
        System.out.println(hotel.getId() + " " + hotel.toJSON());

        // Close the database
        database.close();
    }
}
// end::hotel-example[]
