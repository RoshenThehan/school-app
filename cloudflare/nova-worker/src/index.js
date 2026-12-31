const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Methods":"GET, POST, OPTIONS","Access-Control-Allow-Headers":"Content-Type, X-NOVA-Key"};
function json(data,status=200){return new Response(JSON.stringify(data),{status,headers:{"Content-Type":"application/json",...cors}})}
export default {async fetch(request,env){
 const url=new URL(request.url);
 if(request.method==="OPTIONS")return new Response(null,{status:204,headers:cors});
 if(url.pathname==="/health"&&request.method==="GET")return json({service:"NOVA AI Gateway",status:"online",backend_configured:Boolean(env.NOVA_API_KEY),model:"@cf/qwen/qwen3.8-27b",provider:"Cloudflare Workers AI"});
 if(url.pathname!=="/v1/chat"||request.method!=="POST")return json({error:"Not found"},404);
 if(!env.NOVA_API_KEY||request.headers.get("X-NOVA-Key")!==env.NOVA_API_KEY)return json({success:false,error:"Unauthorized"},401);
 let body;try{body=await request.json()}catch{return json({success:false,error:"Invalid JSON"},400)}
 const message=typeof body.message==="string"?body.message.trim():"";
 if(!message)return json({success:false,error:"Message is required"},400);
 const history=Array.isArray(body.history)?body.history.slice(-8):[];
 const messages=[{role:"system",content:"You are NOVA, the helpful AI assistant inside Bandagiriya National School. Be accurate, clear, respectful, and concise. For school matters, do not invent official information, marks, schedules, or policies. Ask the user to check with school staff when information is not provided."},...history.filter(x=>x&&["user","assistant"].includes(x.role)&&typeof x.content==="string").map(x=>({role:x.role,content:x.content})),{role:"user",content:message}];
 try{const result=await env.AI.run("@cf/qwen/qwen3.8-27b",{messages,reasoning_effort:"low"});const answer=result?.choices?.[0]?.message?.content??result?.response??result?.result?.response??"";if(!answer)return json({success:false,error:"The AI model returned an empty response."},502);return json({success:true,answer:String(answer).trim(),model:"@cf/qwen/qwen3.8-27b"});}catch(error){return json({success:false,error:"AI inference failed",details:String(error?.message||error)},502)}
}};