import { SHOP_FAQS } from './shopFacts';

export default function ShopAnswers() {
  return (
    <section className="mt-16 max-w-3xl" aria-labelledby="volt254-questions">
      <h2 id="volt254-questions" className="text-xl font-bold text-gray-900">Questions about Volt254</h2>
      <div className="mt-4 divide-y divide-gray-200 rounded-xl border border-gray-200 bg-white">
        {SHOP_FAQS.map(({ question, answer }, index) => (
          <details key={question} open={index === 0} className="px-4 py-3">
            <summary className="cursor-pointer font-semibold text-gray-900">{question}</summary>
            <p className="faq-answer mt-2 text-sm leading-6 text-gray-600">{answer}</p>
          </details>
        ))}
      </div>
    </section>
  );
}
