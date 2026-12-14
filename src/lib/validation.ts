export const money = (value: number) => Math.round((value + Number.EPSILON) * 100) / 100;
export const validStockMovement = (type:string, change:number) => ['purchase','wastage','adjustment'].includes(type) && change !== 0 && Number.isFinite(change);
export const expectedCash = (opening:number,cashSales:number,paidIn:number,paidOut:number) => money(opening+cashSales+paidIn-paidOut);
export const canTransitionOnlineOrder = (from:string,to:string) => ({waiting:['accepted','rejected','cancelled'],accepted:['preparing','cancelled'],preparing:['ready','cancelled'],ready:['completed','cancelled']}[from]||[]).includes(to);
