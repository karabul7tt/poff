import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Kilitli bir uygulama veya web sitesi açıldığında iOS tarafından gösterilen
/// özel markalı "poff" kilit ekranı.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    private let brandBlue = UIColor(red: 0.145, green: 0.388, blue: 0.922, alpha: 1.0)
    private let obsidianBg = UIColor(red: 0.067, green: 0.075, blue: 0.094, alpha: 1.0)

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeShield(targetName: application.localizedDisplayName)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        makeShield(targetName: application.localizedDisplayName ?? category.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeShield(targetName: webDomain.domain)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        makeShield(targetName: webDomain.domain ?? category.localizedDisplayName)
    }

    private func makeShield(targetName: String?) -> ShieldConfiguration {
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 44, weight: .semibold)
        let icon = UIImage(systemName: "lock.fill", withConfiguration: symbolConfig)?
            .withTintColor(brandBlue, renderingMode: .alwaysOriginal)

        let subtitleText: String
        if let name = targetName, !name.isEmpty {
            subtitleText = "\(name) fiziksel poff bloğunla kilitli.\nAçmak için iPhone'unu bloğa dokundur."
        } else {
            subtitleText = "Bu uygulama fiziksel poff bloğunla kilitli.\nAçmak için iPhone'unu bloğa dokundur."
        }

        return ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterialDark,
            backgroundColor: obsidianBg,
            icon: icon,
            title: ShieldConfiguration.Label(text: "poff aktif", color: .white),
            subtitle: ShieldConfiguration.Label(text: subtitleText, color: UIColor(white: 0.72, alpha: 1.0)),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Tamam", color: .white),
            primaryButtonBackgroundColor: brandBlue,
            secondaryButtonLabel: nil
        )
    }
}
