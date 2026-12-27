import type { Metadata } from 'next'
import './globals.css'
export const metadata: Metadata = { title: 'Itapoã • Gestão de encomendas', description: 'Gestão inteligente para Padaria Itapoã' }
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="pt-BR"><body>{children}</body></html> }
