import Foundation

// Usage : test <dossier Resources> <dossier de sortie> <lien YouTube> <m4a|mp3|mp4>
let args = CommandLine.arguments
precondition(Engine.youTubeURL("https://youtu.be/abc") != nil)
precondition(Engine.youTubeURL("https://music.youtube.com/watch?v=abc") != nil)
precondition(Engine.youTubeURL("https://notyoutube.com/watch?v=abc") == nil)
precondition(Engine.youTubeURL("--exec=rm") == nil)

let engine = Engine(resources: URL(fileURLWithPath: args[1]))
let file = try await engine.download(Engine.youTubeURL(args[3])!, as: Format(rawValue: args[4])!,
                                     to: URL(fileURLWithPath: args[2])) { _ in }
print(file.path)
