import { Footer } from './components/Footer'

function App() {
  return (
    <div className="min-h-screen bg-background flex flex-col">
      <main className="flex-1 flex items-center justify-center">
        <h1 className="text-4xl font-bold text-foreground">
          Preview2Publish
        </h1>
      </main>
      <Footer />
    </div>
  )
}

export default App