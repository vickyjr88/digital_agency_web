import { Shield } from 'lucide-react';
import SEO from '../../components/SEO';
import { STORE_NAME } from '../../config/store';

export default function Privacy() {
  const sections = [
    {
      title: '1. Information We Collect',
      content: `We collect information that you provide directly to us, including:

• Account information (name, email, password)
• Order details (your name, phone number, delivery area and what you ordered)
• Shop details, if you sell (shop name, WhatsApp number, location and products)
• Creator profile information, if you promote products (bio, social media handles, audience demographics)
• Payment information (processed securely through third-party processors)
• Campaign and content data
• Communications between users on the platform`
    },
    {
      title: '2. How We Use Your Information',
      content: `We use the information we collect to:

• Provide, maintain, and improve our services
• Pass your order to the shop you are buying from
• Process transactions and send related information
• Confirm your email address
• Send technical notices, updates, and support messages
• Respond to your comments and questions
• Analyze usage patterns and optimize user experience
• Detect and prevent fraud and abuse`
    },
    {
      title: '3. Information Sharing',
      content: `We do not sell your personal information. We may share your information:

• With the shop you order from, so it can confirm and deliver your order
• With service providers who assist in our operations
• When required by law or to respond to legal process
• To protect the rights and safety of Volt254 and our users
• With your consent or at your direction
• In connection with a merger, acquisition, or sale of assets`
    },
    {
      title: '4. Data Security',
      content: `We implement appropriate technical and organizational measures to protect your personal information, including:

• Encryption of data in transit and at rest
• Regular security assessments and updates
• Access controls and authentication
• Secure payment processing through PCI-compliant providers
• Employee training on data protection`
    },
    {
      title: '5. Your Rights',
      content: `You have the right to:

• Access your personal information
• Correct inaccurate data
• Request deletion of your data
• Object to processing of your information
• Export your data in a portable format
• Withdraw consent at any time

To exercise these rights, please contact us at info@vitaldigitalmedia.net`
    },
    {
      title: '6. Cookies and Tracking',
      content: `We use cookies and similar technologies to:

• Keep you signed in
• Remember your preferences
• Analyze site traffic and usage
• Provide personalized content

You can control cookies through your browser settings.`
    },
    {
      title: '7. Third-Party Services',
      content: `Our platform integrates with third-party services like:

• WhatsApp (orders are sent to shops as WhatsApp messages)
• Email delivery services (to send you confirmation codes)
• Social media platforms (for profile verification)
• Payment processors (Paystack for secure payments)
• Analytics tools (to understand user behavior)

These services have their own privacy policies governing their data practices.`
    },
    {
      title: '8. Data Retention',
      content: `We retain your information for as long as your account is active or as needed to provide services. We may also retain information to comply with legal obligations, resolve disputes, and enforce our agreements.`
    },
    {
      title: '9. Children\'s Privacy',
      content: `Our services are not directed to individuals under 18. We do not knowingly collect personal information from children. If you believe a child has provided us with personal information, please contact us.`
    },
    {
      title: '10. The Volt254 Mobile App',
      content: `The Volt254 app for Android and iPhone works without an account. Signing in is optional. This is what it does with your information:

• When you place an order: the app sends your name, phone number, delivery area, notes and the items in your cart to Volt254. We save the order and give you a WhatsApp message to send to each shop in your order. The shop sees your order so it can confirm the price, delivery and payment with you.
• On your phone only: your cart, your saved products when you aren't signed in, and your name, phone number and delivery area (so you don't type them again next time) are kept on your phone. Deleting the app removes them.
• If you sign in: the app uses your Volt254 account (name, email and password, the same account as on volt254.co.ke) and keeps your saved products on it, so they show on any phone you sign in on. Your sign-in is kept in your phone's secure storage.
• Usage counts: the app tells Volt254 when a product is viewed, added to the cart or shared, when a WhatsApp button is tapped, what is searched for, and which cars and places to stay are opened. These counts don't include your name, phone number or any ID for you or your phone. We use them to see which products, shops and listings people look at.
• Car hire and stays: cars come from Garime (garime.co.ke) and places to stay from Mahali Stays. When you tap Book, their website opens and their privacy policies apply there.
• WhatsApp: messages you send to shops go through WhatsApp, under WhatsApp's own terms.
• What the app doesn't collect: your location, contacts, photos, files, advertising ID or payment card details. The app shows no ads.

You can delete your account in the app (Saved, then the account button, then Delete account). To ask what we hold about you or to have your orders deleted, see volt254.co.ke/delete-data or contact us as in section 12.`
    },
    {
      title: '11. Changes to This Policy',
      content: `We may update this privacy policy from time to time. We will notify you of material changes by posting the new policy on this page and updating the "Last Updated" date.`
    },
    {
      title: '12. Contact Us',
      content: `If you have questions about this privacy policy, please contact us at:

Email: info@vitaldigitalmedia.net
WhatsApp: +254 727 206415
Address: Nairobi, Kenya`
    }
  ];

  return (
    <div className="min-h-screen bg-white">
      <SEO
        title="Privacy Policy — Volt254"
        siteName={STORE_NAME}
        description="Read Volt254's privacy policy to understand how we collect, use, and protect your personal information. We prioritize data security and transparency."
        keywords="privacy policy, data protection, user privacy, Volt254 security, data protection Kenya"
        type="website"
      />
      {/* Hero Section */}
      <section className="bg-gradient-to-br from-blue-600 to-indigo-700 text-white py-20">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex items-center justify-center mb-6">
            <Shield className="w-16 h-16" />
          </div>
          <h1 className="text-4xl md:text-5xl font-bold mb-6 text-center">Privacy Policy</h1>
          <p className="text-xl text-blue-100 max-w-3xl mx-auto text-center">
            Last Updated: December 22, 2026
          </p>
        </div>
      </section>

      {/* Content Section */}
      <section className="py-16">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="prose prose-lg max-w-none">
            <p className="text-xl text-gray-600 mb-8">
              At Volt254, we take your privacy seriously. This Privacy Policy explains how we collect,
              use, disclose, and safeguard your information when you shop, sell or promote on Volt254, on the website or in the Volt254 app.
            </p>

            <div className="space-y-8">
              {sections.map((section, index) => (
                <div key={index} className="border-b border-gray-200 pb-8 last:border-b-0">
                  <h2 className="text-2xl font-bold text-gray-900 mb-4">{section.title}</h2>
                  <div className="text-gray-600 whitespace-pre-line">{section.content}</div>
                </div>
              ))}
            </div>

            {/* Summary Box */}
            <div className="mt-12 p-6 bg-blue-50 border border-blue-200 rounded-xl">
              <h3 className="text-xl font-semibold text-blue-900 mb-3">In Summary</h3>
              <ul className="space-y-2 text-blue-800">
                <li>✓ We collect only necessary information to provide our services</li>
                <li>✓ We never sell your personal data</li>
                <li>✓ You have full control over your data</li>
                <li>✓ We use industry-standard security measures</li>
                <li>✓ You can ask us to delete your account and data at any time</li>
              </ul>
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}
