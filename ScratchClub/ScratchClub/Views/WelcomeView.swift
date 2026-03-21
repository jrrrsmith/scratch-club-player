import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject var library: LibraryStore

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "waveform.circle")
                .font(.system(size: 80))
                .foregroundStyle(Color.accentColor)

            Text("Scratch Club")
                .font(.largeTitle.bold())

            Text("Select the folder containing your Scratch Club audio files to get started.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)

            Button("Choose Folder…") {
                library.chooseFolder()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
