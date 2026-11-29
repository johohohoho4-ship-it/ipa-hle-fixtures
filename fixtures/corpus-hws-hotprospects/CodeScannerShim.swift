//
//  CodeScannerShim.swift
//  HotProspectsCorpus
//
//  Ersatz für die SPM-Abhängigkeit twostraws/CodeScanner (CodeScanner 2.4.1).
//  Der Korpus baut ohne Paketabhängigkeit und ohne Kamerazugriff; statt des
//  Kamerabilds zeigt das Sheet einen simulierten Scan.
//

import AVFoundation
import SwiftUI

struct ScanResult: Equatable {
    let string: String
}

enum ScanError: Error {
    case simulationUnavailable
}

/// Minimaler Ersatz für `CodeScannerView` mit derselben Aufrufsignatur.
struct CodeScannerView: View {
    let codeTypes: [AVMetadataObject.ObjectType]
    let simulatedData: String
    let completion: (Result<ScanResult, ScanError>) -> Void

    @Environment(\.dismiss) private var dismiss

    init(
        codeTypes: [AVMetadataObject.ObjectType],
        simulatedData: String = "",
        completion: @escaping (Result<ScanResult, ScanError>) -> Void
    ) {
        self.codeTypes = codeTypes
        self.simulatedData = simulatedData
        self.completion = completion
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("Kamera-Scanner im Korpus durch einen simulierten Scan ersetzt (\(codeTypes.count) Code-Typ).")
                    .multilineTextAlignment(.center)
                    .padding()

                Button("Simulierten Scan einfügen") {
                    completion(.success(ScanResult(string: simulatedData)))
                    dismiss()
                }
                .accessibilityIdentifier("scanner.simulate")

                Button("Abbrechen") {
                    completion(.failure(.simulationUnavailable))
                    dismiss()
                }
                .accessibilityIdentifier("scanner.cancel")
            }
            .navigationTitle("Scan Code")
        }
    }
}
