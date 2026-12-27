import {AdminShell} from '@/components/admin-shell'
import {SectionPage} from '@/components/section-page'
const titles:Record<string,string>={agenda:'Agenda',entregas:'Entregas',produtos:'Produtos',clientes:'Clientes',financeiro:'Financeiro',configuracoes:'Configurações'}
export default async function Page({params}:{params:Promise<{section:string}>}){const {section}=await params;return <AdminShell title={titles[section]||'Gestão'} subtitle="PADARIA ITAPOÃ · BELO HORIZONTE"><SectionPage section={section}/></AdminShell>}
