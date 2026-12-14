export type MenuItem={id:string; name:string; description?:string; price:number; category:string; category_id?:string|null; image_url?:string; is_available:boolean};
export type CartLine={item:MenuItem; quantity:number};
export type OnlineOrder={id:string; sequence_no:number; customer_name:string; customer_phone?:string; special_instructions?:string; total:number; status:'waiting'|'accepted'|'rejected'|'preparing'|'ready'|'completed'|'cancelled'; payment_status:'unpaid'|'paid'|'pending_verification'; created_at:string; online_order_items:{name:string; quantity:number; unit_price:number}[]};
