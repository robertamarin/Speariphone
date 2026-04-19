//
//  Cameras.swift
//  Speariphone
//
//  Flat catalog of California dive / surf live cameras, mirrored from
//  src/data/cameras.js in the web app. The hero is UCSD's PIERVIZ at
//  Scripps, which gives the user a real underwater view plus the
//  visibility sensors that anchor the SoCal visibility model.
//

import Foundation

struct LiveCamera: Identifiable, Hashable, Codable {
    var id: String { url }
    let name: String
    let region: String
    let provider: String
    let url: String
    let featured: Bool
    let note: String?

    init(name: String, region: String, provider: String, url: String,
         featured: Bool = false, note: String? = nil) {
        self.name = name
        self.region = region
        self.provider = provider
        self.url = url
        self.featured = featured
        self.note = note
    }
}

enum Cameras {

    static let all: [LiveCamera] = [
        // MARK: - Featured
        LiveCamera(
            name: "Scripps Pier Underwater (PIERVIZ)",
            region: "Featured",
            provider: "UCSD COOLab",
            url: "https://coollab.ucsd.edu/pierviz/",
            featured: true,
            note: "Live underwater camera plus visibility sensors at Scripps Pier. Ground truth for SoCal visibility."),

        // MARK: - San Diego
        LiveCamera(name: "Windansea", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/windansea/5842041f4e65fad6a770883c"),
        LiveCamera(name: "Bird Rock", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/birdrock/5842041f4e65fad6a770883a"),
        LiveCamera(name: "La Jolla Shores", region: "San Diego", provider: "HDOnTap",
                   url: "https://hdontap.com/stream/532541/la-jolla-shores-live-surf-cam/"),
        LiveCamera(name: "Pacific Beach", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/pacific-beach/5842041f4e65fad6a7708841"),
        LiveCamera(name: "Sunset Cliffs", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/sunset-cliffs/5842041f4e65fad6a7708840"),
        LiveCamera(name: "Del Mar Beach North", region: "San Diego", provider: "HDOnTap",
                   url: "https://hdontap.com/stream/199841/del-mar-beach-north-live-webcam/"),
        LiveCamera(name: "Del Mar", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/del-mar/5842041f4e65fad6a77088af"),
        LiveCamera(name: "Swami's", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/swami-s/5842041f4e65fad6a77088b4"),
        LiveCamera(name: "Carlsbad", region: "San Diego", provider: "HDOnTap",
                   url: "https://hdontap.com/stream/155380/carlsbad-beach-surf-live-webcam/"),
        LiveCamera(name: "Oceanside Pier", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/oceanside-pier/5842041f4e65fad6a7708835"),
        LiveCamera(name: "Oceanside Harbor", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/oceanside-harbor/5842041f4e65fad6a7708832"),
        LiveCamera(name: "Imperial Beach Pier", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/imperial-beach-pier/5842041f4e65fad6a7708844"),
        LiveCamera(name: "Coronado Beach", region: "San Diego", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/coronado-beach/5842041f4e65fad6a77088ce"),
        LiveCamera(name: "Hotel Del Coronado", region: "San Diego", provider: "HDOnTap",
                   url: "https://hdontap.com/stream/964952/hotel-del-coronado-4k-roaming-live-cam/"),

        // MARK: - Orange County
        LiveCamera(name: "Salt Creek", region: "Orange", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/salt-creek/5842041f4e65fad6a7708828"),
        LiveCamera(name: "Doheny State Beach", region: "Orange", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/doheny-state-beach/5842041f4e65fad6a7708827"),
        LiveCamera(name: "Brooks Street", region: "Orange", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/brooks-street/5842041f4e65fad6a770882a"),
        LiveCamera(name: "Crystal Cove", region: "Orange", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/crystal-cove/5842041f4e65fad6a7708829"),
        LiveCamera(name: "Newport Point", region: "Orange", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/newport-point/5842041f4e65fad6a77088f2"),
        LiveCamera(name: "The Wedge", region: "Orange", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/the-wedge/5842041f4e65fad6a770882b"),
        LiveCamera(name: "HB Pier North", region: "Orange", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/hb-pier-northside-southern-california_4223/"),
        LiveCamera(name: "HB Pier South", region: "Orange", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/huntington-beach-pier-southside/5842041f4e65fad6a77088ed"),
        LiveCamera(name: "C Street", region: "Orange", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/c-st-/5842041f4e65fad6a7708828"),

        // MARK: - LA / Ventura / SB
        LiveCamera(name: "Redondo Breakwater", region: "LA", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/redondo-breakwater/5842041f4e65fad6a7708921"),
        LiveCamera(name: "El Porto", region: "LA", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/el-porto/5842041f4e65fad6a7708906"),
        LiveCamera(name: "Santa Monica Beach", region: "LA", provider: "explore.org",
                   url: "https://explore.org/livecams/santa-monica-beach/santa-monica-beach-cam"),
        LiveCamera(name: "Malibu First Point", region: "LA", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/malibu-first-point/584204214e65fad6a7709b9f"),
        LiveCamera(name: "Zuma Beach", region: "LA", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/zuma-beach/5afb6566bb6fd9001a250fbb"),
        LiveCamera(name: "Leo Carrillo", region: "LA", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/leo-carrillo/5842041f4e65fad6a770893f"),
        LiveCamera(name: "Ventura Point", region: "Ventura", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/ventura-point/584204204e65fad6a77096b1"),
        LiveCamera(name: "Anacapa Island Cove", region: "Ventura", provider: "explore.org",
                   url: "https://explore.org/livecams/oceans/channel-islands-national-park-anacapa-island-cove"),
        LiveCamera(name: "El Capitan", region: "Santa Barbara", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/el-capitan/5842041f4e65fad6a7708968"),
        LiveCamera(name: "Leadbetter Point", region: "Santa Barbara", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/leadbetter-point/5842041f4e65fad6a7708960"),

        // MARK: - Central / Northern CA
        LiveCamera(name: "Monterey Bay", region: "Monterey", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/monterey-bay/584204214e65fad6a7709d05"),
        LiveCamera(name: "Monterey Bay Aquarium", region: "Monterey", provider: "MBAquarium",
                   url: "https://www.montereybayaquarium.org/animals/live-cams/monterey-bay-cam"),
        LiveCamera(name: "Lovers Point", region: "Monterey", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/lovers-point/5842041f4e65fad6a7708bbc"),
        LiveCamera(name: "Mavericks", region: "San Mateo", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/maverick-s/5842041f4e65fad6a7708801"),
        LiveCamera(name: "Bodega Bay", region: "Sonoma", provider: "Surfline",
                   url: "https://www.surfline.com/surf-reports-forecasts-cams/united-states/california/sonoma-county/bodega-bay/5329735"),
        LiveCamera(name: "Trinidad State Beach", region: "Humboldt", provider: "Surfline",
                   url: "https://www.surfline.com/surf-report/trinidad-state-beach/640a3fab606c458564b0a46f"),

        // MARK: - Directory
        LiveCamera(name: "LiveBeaches · California Directory", region: "All", provider: "LiveBeaches",
                   url: "https://www.livebeaches.com/state/california/"),
    ]

    /// All distinct region labels in display order.
    static var regions: [String] {
        var seen = Set<String>()
        var out: [String] = []
        for c in all where !seen.contains(c.region) {
            seen.insert(c.region)
            out.append(c.region)
        }
        return out
    }

    static var featured: [LiveCamera] { all.filter(\.featured) }
}
