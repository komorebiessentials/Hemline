import SwiftUI

/// Morning Ritual Card - A beautiful daily check-in experience
struct MorningRitualCard: View {
    let advice: HemlineAdvice?
    @StateObject private var moodManager = MoodManager.shared
    @State private var showMoodPicker = false
    @State private var selectedMood: MoodType?
    @State private var animateAffirmation = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Image(systemName: "sunrise.fill")
                    .font(.title2)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .pink],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Text("Morning Ritual")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                if moodManager.currentStreak > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .foregroundColor(.orange)
                        Text("\(moodManager.currentStreak)")
                            .font(.caption)
                            .fontWeight(.bold)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.15))
                    .cornerRadius(12)
                }
            }
            
            Divider()
            
            // Mood Check-In Section
            VStack(alignment: .leading, spacing: 10) {
                Text("How are you feeling?")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if let todaysMood = moodManager.todaysMood {
                    // Already logged today
                    HStack {
                        Text(todaysMood.mood.rawValue)
                            .font(.system(size: 36))
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("You're feeling \(todaysMood.mood.label.lowercased())")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Text("Logged \(formattedTime(todaysMood.date))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Button(action: { showMoodPicker = true }) {
                            Image(systemName: "pencil.circle")
                                .font(.title3)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(moodBackground(for: todaysMood.mood))
                    .cornerRadius(16)
                } else {
                    // Mood picker
                    MoodPickerRow(selectedMood: $selectedMood, onSelect: { mood in
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            moodManager.logMood(mood)
                        }
                    })
                }
            }
            
            // Daily Affirmation
            if let affirmation = advice?.daily_affirmation {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundColor(.purple)
                        Text("Today's Affirmation")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.secondary)
                            .textCase(.uppercase)
                    }
                    
                    Text(affirmation)
                        .font(.custom("PlayfairDisplay-Italic", size: 18))
                        .foregroundColor(.primary)
                        .opacity(animateAffirmation ? 1 : 0)
                        .offset(y: animateAffirmation ? 0 : 10)
                        .onAppear {
                            withAnimation(.easeOut(duration: 0.6).delay(0.3)) {
                                animateAffirmation = true
                            }
                        }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    LinearGradient(
                        colors: [Color.purple.opacity(0.1), Color.pink.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(16)
            }
            
            // One Thing Today
            if let oneThing = advice?.one_thing_today {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.green.opacity(0.15))
                            .frame(width: 40, height: 40)
                        
                        Image(systemName: "target")
                            .font(.title3)
                            .foregroundColor(.green)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ONE THING TODAY")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.secondary)
                        
                        Text(oneThing)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.08))
                .cornerRadius(16)
            }
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.08), radius: 15, x: 0, y: 8)
        .padding(.horizontal)
        .sheet(isPresented: $showMoodPicker) {
            MoodEditSheet(currentMood: moodManager.todaysMood?.mood) { newMood in
                moodManager.logMood(newMood)
            }
            .presentationDetents([.height(300)])
        }
    }
    
    private func moodBackground(for mood: MoodType) -> some View {
        switch mood {
        case .amazing:
            return LinearGradient(colors: [.purple.opacity(0.15), .pink.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .happy:
            return LinearGradient(colors: [.yellow.opacity(0.15), .orange.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .neutral:
            return LinearGradient(colors: [.gray.opacity(0.1), .gray.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .sad:
            return LinearGradient(colors: [.blue.opacity(0.15), .cyan.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .stressed:
            return LinearGradient(colors: [.red.opacity(0.15), .orange.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .calm:
            return LinearGradient(colors: [.green.opacity(0.15), .mint.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    
    private func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

/// Horizontal mood picker row
struct MoodPickerRow: View {
    @Binding var selectedMood: MoodType?
    let onSelect: (MoodType) -> Void
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(MoodType.allCases, id: \.self) { mood in
                MoodButton(mood: mood, isSelected: selectedMood == mood) {
                    selectedMood = mood
                    onSelect(mood)
                }
            }
        }
    }
}

/// Individual mood button
struct MoodButton: View {
    let mood: MoodType
    let isSelected: Bool
    let onTap: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: {
            isPressed = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                isPressed = false
                onTap()
            }
        }) {
            VStack(spacing: 4) {
                Text(mood.rawValue)
                    .font(.system(size: 28))
                    .scaleEffect(isPressed ? 1.3 : 1.0)
                
                Text(mood.label)
                    .font(.caption2)
                    .foregroundColor(isSelected ? .primary : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(isSelected ? Color.primary.opacity(0.1) : Color.clear)
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3), value: isPressed)
    }
}

/// Sheet for editing mood
struct MoodEditSheet: View {
    let currentMood: MoodType?
    let onSave: (MoodType) -> Void
    @Environment(\.dismiss) var dismiss
    @State private var selectedMood: MoodType?
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Update Your Mood")
                .font(.headline)
                .padding(.top)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 16) {
                ForEach(MoodType.allCases, id: \.self) { mood in
                    Button(action: {
                        selectedMood = mood
                    }) {
                        VStack(spacing: 8) {
                            Text(mood.rawValue)
                                .font(.system(size: 40))
                            
                            Text(mood.label)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(selectedMood == mood ? Color.primary.opacity(0.1) : Color.secondary.opacity(0.05))
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(selectedMood == mood ? Color.primary : Color.clear, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            
            Button(action: {
                if let mood = selectedMood {
                    onSave(mood)
                    dismiss()
                }
            }) {
                Text("Save")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(selectedMood != nil ? Color.primary : Color.gray)
                    .foregroundColor(Color(.systemBackground))
                    .cornerRadius(16)
            }
            .disabled(selectedMood == nil)
            .padding(.horizontal)
            
            Spacer()
        }
        .onAppear {
            selectedMood = currentMood
        }
    }
}

#if DEBUG
#Preview {
    ZStack {
        LinearGradient(
            colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        
        ScrollView {
            MorningRitualCard(advice: HemlineAdvice(
                hair_advice: "Test",
                outfit_advice: "Test",
                mood: "sunny",
                compliment: "Icon",
                hair_reasoning: nil,
                outfit_reasoning: nil,
                pro_tip: nil,
                daily_affirmation: "You are capable of amazing things. Today is full of possibilities.",
                one_thing_today: "Take a 5-minute walk outside and notice something beautiful."
            ))
        }
    }
}
#endif
