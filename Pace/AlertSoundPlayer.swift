import Foundation
import AVFoundation
import AudioToolbox

final class AlertSoundPlayer: NSObject, AVAudioPlayerDelegate {
    static let shared = AlertSoundPlayer()
    private var player: AVAudioPlayer?

    func playAlert(fallbackSystemSoundID: SystemSoundID) {
        // Try bundled MP3 first
        if let url = Bundle.main.url(forResource: "alert", withExtension: "mp3") {
            do {
                try configureAudioSessionForAlerts()
                player = try AVAudioPlayer(contentsOf: url)
                player?.delegate = self
                player?.prepareToPlay()
                player?.play()
                return
            } catch {
                // Fallback to system sound if MP3 fails
                AudioServicesPlaySystemSound(fallbackSystemSoundID)
            }
        } else {
            // Fallback to system sound if no MP3 present
            AudioServicesPlaySystemSound(fallbackSystemSoundID)
        }
    }

    private func configureAudioSessionForAlerts() throws {
        let session = AVAudioSession.sharedInstance()
        // .playback bypasses Silent Mode. .duckOthers lowers other audio while playing.
        try session.setCategory(.playback, options: [.duckOthers])
        try session.setActive(true, options: [])
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}
