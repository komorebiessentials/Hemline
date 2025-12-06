import SwiftUI

struct DetailedAdviceView: View {
    let advice: HemlineAdvice
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 30) {
                    // Header
                    HStack {
                        Spacer()
                        Button(action: { dismiss() }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal)
                    
                    Text("The Breakdown")
                        .font(.custom("PlayfairDisplay-Bold", size: 36))
                        .foregroundColor(.primary)
                    
                    // Outfit Section
                    DetailSection(
                        icon: "tshirt.fill",
                        title: "Outfit",
                        advice: advice.outfit_advice,
                        reasoning: advice.outfit_reasoning ?? "Because you need to slay."
                    )
                    
                    // Hair Section
                    DetailSection(
                        icon: "scissors",
                        title: "Hair",
                        advice: advice.hair_advice,
                        reasoning: advice.hair_reasoning ?? "Because bad hair days are cancelled."
                    )
                    
                    Spacer()
                }
                .padding()
            }
        }
    }
}

struct DetailSection: View {
    let icon: String
    let title: String
    let advice: String
    let reasoning: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.blue)
                Text(title.uppercased())
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
            }
            
            Text(advice)
                .font(.title3)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 5) {
                Text("WHY?")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
                
                Text(reasoning)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .italic()
            }
        }
        .padding(25)
        .background(.ultraThinMaterial)
        .cornerRadius(25)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
}
