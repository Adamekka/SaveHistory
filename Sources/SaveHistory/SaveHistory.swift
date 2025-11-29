//
//  SaveHistory.swift
//
//  Copyright © 2025 Adam Cvikl
//

import ArgumentParser
import Clibgit2
import Dispatch
import Foundation
import SwiftGit2

@main
struct SaveHistory: ParsableCommand {
    static let configuration: CommandConfiguration = .init(
        abstract: "Watch a directory and save any changes using git.",
        version: "0.0.0",
    )

    @Argument(
        help: "Path to directory to watch.",
        transform: { URL(fileURLWithPath: $0) },
    ) var url: URL

    mutating func run() throws {
        _ = try SwiftGit2Init().get()
        _ = try self.url.checkResourceIsReachable()

        let resourceValues: URLResourceValues = try url.resourceValues(forKeys: [.isDirectoryKey])
        guard resourceValues.isDirectory == true else {
            throw ValidationError("Path must be a directory.")
        }

        let repo: Repository = try (try? .at(self.url).get())
            ?? ({
                let r: Repository = try .create(at: self.url).get()
                let process: Process = .init()
                process.launchPath = "/usr/bin/env"
                process.arguments = [
                    "git",
                    "-C", self.url.path,
                    "commit",
                    "--allow-empty",
                    "-m", "init",
                ]
                try process.run()
                process.waitUntilExit()
                return r
            }())

        let fd: Int32 = open(url.path, O_EVTONLY)
        guard fd >= 0 else {
            throw ValidationError("Unable to open directory for watching.")
        }

        let queue: DispatchQueue = .init(label: "watch-\(self.url.path)")
        let source: DispatchSourceFileSystemObject = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .delete, .extend, .attrib, .link, .rename, .revoke],
            queue: queue,
        )

        source.setEventHandler { [self] in
            print("Change detected in \(self.url.path)")

            let addProcess: Process = .init()
            addProcess.launchPath = "/usr/bin/env"
            addProcess.arguments = [
                "git",
                "-C", self.url.path,
                "add",
                "-A",
            ]
            do {
                try addProcess.run()
                addProcess.waitUntilExit()
            } catch {
                print("git add -A failed: \(error)")
                return
            }

            let time: Date = .init()
            switch repo.commit(
                message: time.description,
                signature: .init(name: "user", email: "example@mail.com"),
            ) {
                case .success:
                    print("Committed changes at \(time)")

                case let .failure(error):
                    print("git commit failed at \(time): \(error)")
            }
        }

        source.setCancelHandler {
            close(fd)
        }

        source.resume()

        dispatchMain()
    }
}
