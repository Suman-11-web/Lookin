import Navbar from './components/Navbar';
import Hero from './components/Hero';
import ProductDemo from './components/ProductDemo';
import Features from './components/Features';
import Security from './components/Security';
import Technology from './components/Technology';
import FAQ from './components/FAQ';
import Download from './components/Download';
import Footer from './components/Footer';

export default function App() {
  return (
    <div className="min-h-screen bg-[#080A0B] text-[#F5F5F7]">
      <Navbar />
      <main>
        <Hero />
        <ProductDemo />
        <Features />
        <Security />
        <Technology />
        <FAQ />
        <Download />
      </main>
      <Footer />
    </div>
  );
}
