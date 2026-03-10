export function Footer() {
  return (
    <footer className="bg-background-secondary border-t border-foreground/10 py-8">
      <div className="max-w-7xl mx-auto px-6 text-center">
        <p className="text-sm text-foreground/70">
          made by{' '}
          <a
            href="https://ifrim.tech"
            target="_blank"
            rel="noopener noreferrer"
            className="font-semibold text-accent hover:text-foreground transition-colors"
          >
            ifrim.tech
          </a>
        </p>
      </div>
    </footer>
  )
}