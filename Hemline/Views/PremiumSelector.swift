import SwiftUI

struct PremiumSelector<T: Hashable & RawRepresentable>: View where T.RawValue == String {
    let title: String
    let options: [T]
    @Binding var selection: T
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary.opacity(0.8))
                .padding(.leading, 5)
            
            HStack(spacing: 0) {
                ForEach(options, id: \.self) { option in
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selection = option
                        }
                    }) {
                        Text(option.rawValue)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(selection == option ? .white : .primary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(
                                ZStack {
                                    if selection == option {
                                        RoundedRectangle(cornerRadius: 20)
                                            .fill(Color.black)
                                            .matchedGeometryEffect(id: "selector", in: namespace)
                                    }
                                }
                            )
                    }
                }
            }
            .padding(4)
            .background(Color.white.opacity(0.4))
            .cornerRadius(24)
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(Color.white.opacity(0.5), lineWidth: 1)
            )
        }
    }
    
    @Namespace private var namespace
}
