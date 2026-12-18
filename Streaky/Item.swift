//
//  Item.swift
//  Streaky
//
//  Created by Sultan Zhalifunnas Musyaffa on 19/12/26.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
