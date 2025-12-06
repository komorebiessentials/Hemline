import SwiftUI
import Combine

struct LoadingView: View {
    @State private var currentTextIndex = 0
    let timer = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()
    
    let roasts = [
        "Judging your outfit...",
        "Consulting the fashion gods...",
        "Calculating frizz factor...",
        "Analyzing humidity levels...",
        "Reviewing your life choices...",
        "Checking with Vogue...",
        "Summoning the glam squad..."
    ]
    
    var body: some View {
        ZStack {
            // Consistent Background
            LinearGradient(
                colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 20) {
                Spacer()
                
                Text(roasts[currentTextIndex])
                    .font(.custom("PlayfairDisplay-Bold", size: 24))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .padding()
                    .id("loadingText-\(currentTextIndex)") // Force transition
                    .transition(.opacity.animation(.easeInOut(duration: 0.5)))
                
                Spacer()
                
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .primary))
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
