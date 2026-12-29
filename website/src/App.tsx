import { useEffect, useState } from 'react';
import CustomCursor from './components/CustomCursor';
import FloatingNav from './components/FloatingNav';
import Hero from './components/Hero';
import ProductDemo from './components/ProductDemo';
import Features from './components/Features';
import Security from './components/Security';
import Technology from './components/Technology';
import FAQ from './components/FAQ';
import Download from './components/Download';
import Footer from './components/Footer';

export default function App() {
  const [theme, setTheme] = useState<'light' | 'dark'>(() => {
    if (typeof window === 'undefined') return 'light';
    const saved = window.localStorage.getItem('lookin-theme');
    return saved === 'dark' ? 'dark' : 'light';
  });

  useEffect(() => {
    const root = document.documentElement;
    if (theme === 'dark') {
      root.classList.add('dark');
    } else {
      root.classList.remove('dark');
    }
    window.localStorage.setItem('lookin-theme', theme);
  }, [theme]);

  const toggleTheme = () => {
    setTheme((prev) => (prev === 'light' ? 'dark' : 'light'));
  };

  return (
    <div className="min-h-screen bg-[#F4FAFF] text-[#1D1D1F] dark:bg-[#060A0F] dark:text-[#F5F5F7] transition-colors duration-300">
      <CustomCursor />
      <FloatingNav theme={theme} onToggleTheme={toggleTheme} />
      <main>
        <Hero theme={theme} />
        <ProductDemo />
        <Features />
        <Security />
        <Technology />
        <FAQ />
        <Download />
      </main>
      <Footer theme={theme} />
    </div>
  );
}
