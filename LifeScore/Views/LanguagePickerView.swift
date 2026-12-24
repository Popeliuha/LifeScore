import SwiftUI

/// The very first screen: pick the app's language before anything else.
/// Written in both languages, since none is chosen yet.
struct LanguagePickerView: View {
    @State private var selection = AppLanguage.deviceDefault

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 10) {
                Text(verbatim: "LifeScore")
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.lifeGreen)
                Text(verbatim: tr("picker.title", in: .uk) + " · " + tr("picker.title", in: .en))
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 12) {
                ForEach(AppLanguage.allCases) { language in
                    Button {
                        selection = language
                    } label: {
                        HStack {
                            Text(verbatim: language.nativeName)
                                .font(.title3.weight(.semibold))
                            Spacer()
                            Image(systemName: selection == language ? "checkmark.circle.fill" : "circle")
                                .font(.title2)
                                .foregroundStyle(selection == language ? Color.lifeGreen : Color.secondary)
                        }
                        .padding(.horizontal, 20)
                        .frame(height: 60)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
                        .overlay {
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(selection == language ? Color.lifeGreen : .clear, lineWidth: 2)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)

            Spacer()

            Button {
                AppLanguage.select(selection)
            } label: {
                Text(verbatim: tr("picker.continue", in: selection))
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(Color.lifeGreen, in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 24)

            Text(verbatim: tr("picker.hint", in: selection))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 12)
        }
    }
}
