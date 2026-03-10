import type { Config } from 'tailwindcss'

export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      fontFamily: {
        sans: ['League Spartan', 'system-ui', 'sans-serif'],
      },
      colors: {
        background: '#fdf8f3',
        'background-secondary': '#f5f0eb',
        accent: '#e4a4bd',
        foreground: '#262626',
      },
      animation: {
        'bounce-slow': 'bounce 4s ease-in-out infinite',
        'reveal-up': 'reveal-up 1s cubic-bezier(0.16, 1, 0.3, 1) forwards',
      },
      keyframes: {
        'reveal-up': {
          '0%': { opacity: '0', transform: 'translateY(40px)' },
          '100%': { opacity: '1', transform: 'translateY(0)' },
        },
      },
    },
  },
  plugins: [],
} satisfies Config