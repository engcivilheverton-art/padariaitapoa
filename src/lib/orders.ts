'use client'
import { seedOrders, type Order } from './data'
const KEY='itapoa-orders-v2'
const LEGACY_KEY='itapoa-orders-v1'
const DEMO_IDS=new Set(['IT-2475','IT-2476','IT-2477','IT-2478','IT-2479','IT-2480','IT-2481'])
export function readOrders():Order[]{if(typeof window==='undefined')return seedOrders;try{const current=localStorage.getItem(KEY);const legacy=current===null?localStorage.getItem(LEGACY_KEY):null;const raw=current??legacy;if(!raw)return seedOrders;const parsed=JSON.parse(raw);if(!Array.isArray(parsed))return seedOrders;const clean=(parsed as Order[]).filter(o=>!DEMO_IDS.has(o.id));if(legacy!==null){localStorage.setItem(KEY,JSON.stringify(clean));localStorage.removeItem(LEGACY_KEY)}return clean}catch{return seedOrders}}
export function saveOrders(orders:Order[]){if(typeof window!=='undefined')localStorage.setItem(KEY,JSON.stringify(orders))}
