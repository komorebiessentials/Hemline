import SwiftUI
import Combine

struct LoadingView: View {
    @State private var currentTextIndex = 0
    let timer = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()
    
    let roasts = [
        "Checking if your hair will survive...",
        "Asking the clouds to behave...",
        "Judging your outfit choice...",
        "Calculating frizz probability...",
        "Consulting the fashion gods...",
        "Scanning for humidity crimes..."
    ]
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 20) {
                Spacer()
                
                Text(roasts[currentTextIndex])
                    .font(.custom("PlayfairDisplay-Bold", size: 24))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding()
                    .id("loadingText-\(currentTextIndex)") // Force transition
                    .transition(.opacity.animation(.easeInOut(duration: 0.5)))
                
                Spacer()
                
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.2)
                    .padding(.bottom, 50)
            }
        }
        .onReceive(timer) { _ in
            withAnimation {
                currentTextIndex = (currentTextIndex + 1) % roasts.count
            }
        }
    }
}

struct LoadingView_Previews: PreviewProvider {
    static var previews: some View {
        LoadingView()
    }
}
