//
//  NOAATideService.swift
//  Speariphone
//
//  NOAA CO-OPS Data API: https://api.tidesandcurrents.noaa.gov/
//  Free, no API key. We request the next 72 hours of high/low predictions.
//

import Foundation

actor NOAATideService {

    private struct Response: Decodable {
        let predictions: [Prediction]?
        struct Prediction: Decodable {
            let t: String   // "2026-04-17 06:44"
            let v: String   // height in feet
            let type: String // "H" or "L"
        }
    }

    func fetchTideEvents(stationID: String) async throws -> [TideEvent] {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyyMMdd"
        fmt.timeZone = TimeZone(identifier: "UTC")
        let begin = fmt.string(from: Date())
        let end = fmt.string(from: Date().addingTimeInterval(3 * 86400))

        var c = URLComponents(string: "https://api.tidesandcurrents.noaa.gov/api/prod/datagetter")!
        c.queryItems = [
            .init(name: "product", value: "predictions"),
            .init(name: "application", value: "speariphone"),
            .init(name: "begin_date", value: begin),
            .init(name: "end_date", value: end),
            .init(name: "datum", value: "MLLW"),
            .init(name: "station", value: stationID),
            .init(name: "time_zone", value: "lst_ldt"),
            .init(name: "units", value: "english"),
            .init(name: "interval", value: "hilo"),
            .init(name: "format", value: "json"),
        ]

        let resp: Response = (try? await HTTP.getJSON(url: c.url!)) ?? Response(predictions: [])
        let predictions = resp.predictions ?? []

        let ts = DateFormatter()
        ts.dateFormat = "yyyy-MM-dd HH:mm"
        ts.timeZone = TimeZone.current
        return predictions.compactMap { p in
            guard let d = ts.date(from: p.t),
                  let h = Double(p.v) else { return nil }
            return TideEvent(time: d, heightFt: h,
                             type: p.type == "H" ? .high : .low)
        }
    }
}
