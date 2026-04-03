export default function Home() {
  return (
    <div className="flex flex-col min-h-full bg-[#0a0a0a] text-white font-sans">
      {/* Header */}
      <header className="w-full flex items-center justify-between px-6 py-4 max-w-5xl mx-auto">
        <div className="flex items-center gap-3">
          <img src="/logo.svg" alt="Low Battery Alert Logo" className="w-10 h-10 object-contain" />
          <span className="font-semibold text-lg tracking-tight">Low Battery Alert</span>
        </div>
        <div className="flex gap-4">
          <a href="https://github.com/suenot/low-battery-alert" target="_blank" rel="noopener noreferrer" className="text-sm font-medium text-zinc-400 hover:text-white transition-colors">GitHub</a>
        </div>
      </header>

      {/* Hero */}
      <section className="relative flex flex-col items-center justify-center px-6 py-32 text-center overflow-hidden">
        {/* Background glow */}
        <div className="absolute inset-0 flex items-center justify-center pointer-events-none">
          <div className="w-[600px] h-[600px] rounded-full bg-red-600/10 blur-[120px]" />
        </div>

        {/* Battery icon */}
        <div className="relative animate-float mb-6 w-32 h-32 sm:w-40 sm:h-40">
          <img src="/logo.svg" alt="Low Battery Alert Icon" className="w-full h-full drop-shadow-2xl" />
        </div>

        <h1 className="relative text-5xl sm:text-7xl font-bold tracking-tight max-w-3xl leading-tight">
          <span className="text-red-500">Low Battery</span> Alert
        </h1>
        <p className="relative mt-6 text-xl sm:text-2xl text-zinc-400 max-w-2xl leading-relaxed">
          Full-screen battery warning for macOS.
          Never miss the moment to plug in your charger again.
        </p>

        <div className="relative mt-10 flex flex-col sm:flex-row gap-4">
          <a
            href="https://github.com/suenot/low-battery-alert/releases"
            className="inline-flex items-center justify-center h-14 px-8 text-lg font-semibold rounded-full bg-red-600 text-white hover:bg-red-500 transition-colors"
          >
            Download for macOS
          </a>
          <a
            href="https://github.com/suenot/low-battery-alert"
            className="inline-flex items-center justify-center h-14 px-8 text-lg font-semibold rounded-full border border-zinc-700 text-zinc-300 hover:border-zinc-500 hover:text-white transition-colors"
          >
            GitHub
          </a>
        </div>
      </section>

      {/* Screenshot / Demo */}
      <section className="flex justify-center px-6 py-16">
        <div className="w-full max-w-4xl rounded-2xl border border-zinc-800 bg-zinc-900/50 overflow-hidden">
          <div className="flex items-center gap-2 px-6 py-4 border-b border-zinc-800">
            <div className="w-3 h-3 rounded-full bg-red-500" />
            <div className="w-3 h-3 rounded-full bg-yellow-500" />
            <div className="w-3 h-3 rounded-full bg-green-500" />
            <span className="ml-3 text-sm text-zinc-500">Low Battery Alert</span>
          </div>
          <div className="flex flex-col items-center justify-center py-16 px-8 bg-[rgba(204,0,0,0.95)] rounded-b-2xl">
            <div className="text-8xl sm:text-[150px] leading-none">
              ⚠️
            </div>
            <p className="mt-6 text-4xl sm:text-7xl font-bold text-white text-center">
              LOW BATTERY!
            </p>
            <p className="mt-4 text-2xl sm:text-5xl text-white/90 font-mono">
              Battery: <span className="font-bold">1%</span>
            </p>
            <p className="mt-4 text-xl sm:text-3xl font-bold text-yellow-400 text-center">
              PLUG IN THE CHARGER NOW!
            </p>
            <p className="mt-6 text-base sm:text-lg text-white/50">
              Press any key or click to dismiss
            </p>
          </div>
        </div>
      </section>

      {/* Features */}
      <section className="px-6 py-24">
        <div className="max-w-5xl mx-auto">
          <h2 className="text-3xl sm:text-4xl font-bold text-center mb-16">
            How It Works
          </h2>
          <div className="grid md:grid-cols-3 gap-8">
            <FeatureCard
              icon="🔋"
              title="Battery Monitoring"
              description="A background script checks your battery level every 60 seconds. Minimal system overhead."
            />
            <FeatureCard
              icon="🖥️"
              title="Full-Screen Alert"
              description="When battery drops below the threshold — an unmissable full-screen warning appears."
            />
            <FeatureCard
              icon="⚙️"
              title="Custom Threshold"
              description="Set your own trigger level — 10%, 15%, 20%, or any value you prefer."
            />
          </div>
        </div>
      </section>

      {/* How to install */}
      <section className="px-6 py-24 border-t border-zinc-800">
        <div className="max-w-3xl mx-auto">
          <h2 className="text-3xl sm:text-4xl font-bold text-center mb-12">
            Installation
          </h2>
          <div className="space-y-6">
            <Step number={1} title="Clone the repository">
              <code className="block bg-zinc-900 border border-zinc-800 rounded-lg px-4 py-3 text-sm font-mono text-zinc-300">
                git clone https://github.com/suenot/low-battery-alert.git
              </code>
            </Step>
            <Step number={2} title="Run the installer">
              <code className="block bg-zinc-900 border border-zinc-800 rounded-lg px-4 py-3 text-sm font-mono text-zinc-300">
                cd low-battery-alert && ./install.sh
              </code>
            </Step>
            <Step number={3} title="You're all set!">
              <p className="text-zinc-400">
                The script will automatically configure background monitoring and
                the full-screen alert.
              </p>
            </Step>
          </div>
        </div>
      </section>

      {/* CTA */}
      <section className="px-6 py-24 text-center">
        <div className="max-w-2xl mx-auto">
          <h2 className="text-3xl sm:text-4xl font-bold mb-6">
            Don&apos;t Let Your Battery Die
          </h2>
          <p className="text-xl text-zinc-400 mb-10">
            Free. Open source. macOS only.
          </p>
          <a
            href="https://github.com/suenot/low-battery-alert"
            className="inline-flex items-center justify-center h-14 px-10 text-lg font-semibold rounded-full bg-red-600 text-white hover:bg-red-500 transition-colors"
          >
            Get Started
          </a>
        </div>
      </section>

      {/* Footer */}
      <footer className="border-t border-zinc-800 px-6 py-8 text-center text-sm text-zinc-500">
        <p>
          Low Battery Alert &copy; {new Date().getFullYear()} &mdash;{" "}
          <a
            href="https://github.com/suenot/low-battery-alert"
            className="text-zinc-400 hover:text-white transition-colors"
          >
            GitHub
          </a>
        </p>
      </footer>
    </div>
  );
}

function FeatureCard({
  icon,
  title,
  description,
}: {
  icon: string;
  title: string;
  description: string;
}) {
  return (
    <div className="rounded-2xl border border-zinc-800 bg-zinc-900/50 p-8 hover:border-zinc-700 transition-colors">
      <div className="text-4xl mb-4">{icon}</div>
      <h3 className="text-xl font-semibold mb-3">{title}</h3>
      <p className="text-zinc-400 leading-relaxed">{description}</p>
    </div>
  );
}

function Step({
  number,
  title,
  children,
}: {
  number: number;
  title: string;
  children: React.ReactNode;
}) {
  return (
    <div className="flex gap-4">
      <div className="flex-shrink-0 w-10 h-10 rounded-full bg-red-600/20 border border-red-600/30 flex items-center justify-center text-red-500 font-bold">
        {number}
      </div>
      <div className="flex-1">
        <h3 className="text-lg font-semibold mb-2">{title}</h3>
        {children}
      </div>
    </div>
  );
}
