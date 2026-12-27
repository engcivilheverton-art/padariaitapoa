# Padaria Itapoã · Sistema de encomendas

MVP web para catálogo, encomendas e operação da Padaria Itapoã. Construído com Next.js App Router, React, TypeScript, Tailwind e Lucide.

## Funcionalidades

- Loja responsiva com catálogo por categorias, carrinho persistente e checkout demonstrativo.
- Painel administrativo com visão geral, pedidos, produção Kanban, agenda, produtos/disponibilidade, clientes, entregas, financeiro e configurações.
- Dados de demonstração persistidos no navegador e compartilhados entre painel e loja no mesmo navegador.
- Migration PostgreSQL/Supabase com entidades centrais, relacionamentos, índices e RLS inicial por estabelecimento.
- WhatsApp claramente identificado em simulação enquanto credenciais oficiais não estiverem configuradas.

## Rodar localmente

1. Instale Node.js 20 ou superior.
2. Execute `npm install`.
3. Copie `.env.example` para `.env.local` e preencha as credenciais Supabase quando disponíveis.
4. Execute `npm run dev` e abra `http://localhost:3000`.

Sem Supabase configurado, o MVP abre com dados demonstrativos no navegador. A persistência local não oferece autenticação multiusuário ou sincronização entre dispositivos, portanto conecte o Supabase antes do uso operacional real.

## Supabase

Crie um projeto PostgreSQL no Supabase e aplique `supabase/migrations/202612260001_initial.sql` pelo SQL Editor ou CLI. Defina `NEXT_PUBLIC_SUPABASE_URL` e `NEXT_PUBLIC_SUPABASE_ANON_KEY`. A chave service role é exclusivamente de servidor e não deve usar o prefixo `NEXT_PUBLIC_`.

O esquema separa estabelecimentos por `stores` e `store_id`. A migration inclui RLS inicial. Antes de produção, conecte Auth, Storage privado para anexos, transações de reserva/capacidade e políticas completas por função.

## WhatsApp

Configure um número aprovado na WhatsApp Business Platform e os templates exigidos pela Meta. Guarde tokens apenas no servidor. Sem credenciais, a interface informa que o envio é simulado e não afirma que mensagens foram entregues. Webhooks devem validar a assinatura Meta e gravar eventos idempotentes antes de atualizar pedidos.

## Rotas

- `/loja` — catálogo público.
- `/carrinho` — checkout demonstrativo.
- `/admin` — dashboard.
- `/admin/pedidos`, `/admin/producao`, `/admin/agenda`, `/admin/produtos`, `/admin/clientes`, `/admin/entregas`, `/admin/financeiro`, `/admin/configuracoes`.

## Próxima etapa de integração

O fluxo atual grava no `localStorage`. Para implantação real, mova leitura e gravação para serviços server side com Supabase, implemente Auth/RLS por perfil, validação de preço e capacidade em transação SQL, rate limiting, idempotência de checkout, armazenamento privado e testes de integração.
