import { Link } from 'react-router-dom';
import { Trash2 } from 'lucide-react';
import SEO from '../../components/SEO';
import { STORE_NAME } from '../../config/store';

const EMAIL = 'info@vitaldigitalmedia.net';
const WHATSAPP = '+254 727 206415';
const WHATSAPP_LINK = 'https://wa.me/254727206415?text=' + encodeURIComponent('Please delete my Volt254 data. The phone number on my orders is: ');

export default function DeleteData() {
  return (
    <div className="min-h-screen bg-white">
      <SEO
        title="Delete your data — Volt254"
        siteName={STORE_NAME}
        description="How to ask Volt254 to delete your orders, details and account, for the Volt254 app and website."
        keywords="delete data, delete account, Volt254 app, data deletion"
        type="website"
      />
      <section className="bg-gradient-to-br from-blue-600 to-indigo-700 text-white py-16">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <div className="flex items-center justify-center mb-6">
            <Trash2 className="w-14 h-14" />
          </div>
          <h1 className="text-4xl md:text-5xl font-bold mb-4">Delete your Volt254 data</h1>
          <p className="text-lg text-blue-100">
            For the Volt254 app on Google Play and the App Store (developer: Infinity Digital Works) and the volt254.co.ke website.
          </p>
        </div>
      </section>

      <section className="py-12">
        <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8 space-y-10 text-gray-700">
          <div>
            <h2 className="text-2xl font-bold text-gray-900 mb-4">Delete your account in the app</h2>
            <ol className="list-decimal pl-6 space-y-3">
              <li>Open the Volt254 app and go to the Saved tab.</li>
              <li>Tap the account button at the top, then Delete account.</li>
              <li>Enter your password and tap Delete for good. Your account is deleted straight away.</li>
            </ol>
          </div>

          <div>
            <h2 className="text-2xl font-bold text-gray-900 mb-4">Or ask us</h2>
            <ol className="list-decimal pl-6 space-y-3">
              <li>
                Email <a className="text-blue-600 underline" href={`mailto:${EMAIL}?subject=${encodeURIComponent('Delete my Volt254 data')}`}>{EMAIL}</a> with
                the subject "Delete my Volt254 data", or message us on WhatsApp at{' '}
                <a className="text-blue-600 underline" href={WHATSAPP_LINK} target="_blank" rel="noreferrer">{WHATSAPP}</a>.
              </li>
              <li>
                Tell us the phone number you used on your orders. If you have a Volt254 account, tell us its email
                address too, and say whether you want the account deleted.
              </li>
              <li>We confirm the request with you on that phone number or email before we delete anything.</li>
              <li>We delete the data within 30 days and tell you when it's done.</li>
            </ol>
            <p className="mt-4">You don't need to sign in to ask. Accounts that run a shop or a creator profile are closed this way too.</p>
          </div>

          <div>
            <h2 className="text-2xl font-bold text-gray-900 mb-4">What we delete</h2>
            <ul className="list-disc pl-6 space-y-2">
              <li>Your name, email, phone number, delivery area and notes on every order you placed in the app or on the website.</li>
              <li>Your Volt254 account, its saved products and the details saved with it (phone number and delivery area).</li>
            </ul>
          </div>

          <div>
            <h2 className="text-2xl font-bold text-gray-900 mb-4">What we keep</h2>
            <ul className="list-disc pl-6 space-y-2">
              <li>
                The items, prices, shop and date of each order, with no name or phone number, so the shops' sales records stay
                correct.
              </li>
              <li>
                App usage counts, such as how often a product is viewed. They never include your name, phone number or any ID
                for you or your phone, so they can't be linked to you.
              </li>
            </ul>
          </div>

          <div>
            <h2 className="text-2xl font-bold text-gray-900 mb-4">Data on your phone and with shops</h2>
            <ul className="list-disc pl-6 space-y-2">
              <li>
                Your cart, and your saved products when you aren't signed in, are kept only on your phone, with the details you
                typed at checkout. Delete the Volt254 app, or clear its storage in your phone's settings, to remove them.
              </li>
              <li>
                WhatsApp messages you sent to a shop stay with that shop and WhatsApp. Ask the shop if you want them removed.
              </li>
            </ul>
          </div>

          <p>
            Read the full <Link className="text-blue-600 underline" to="/privacy">privacy policy</Link>, including the section on the
            Volt254 app.
          </p>
        </div>
      </section>
    </div>
  );
}
