'use client'
import { seedOrders, type Order } from './data'
const KEY='itapoa-orders-v1'
export function readOrders():Order[]{if(typeof window==='undefined')return seedOrders;try{return JSON.parse(localStorage.getItem(KEY)||'null')||seedOrders}catch{return seedOrders}}
export function saveOrders(orders:Order[]){if(typeof window!=='undefined')localStorage.setItem(KEY,JSON.stringify(orders))}
