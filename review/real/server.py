"""Single-threaded English to Chinese OPUS-MT server. Every POST runs inference."""
import json,time,sys,re,csv
from http.server import HTTPServer,BaseHTTPRequestHandler
import ctranslate2 as ct,sentencepiece as sp
p=sys.argv[1]
s=sp.SentencePieceProcessor(model_file=p+'/sentencepiece.model')
m=ct.Translator(p+'/model',intra_threads=2,inter_threads=1)
def translate(x):
    tokens=s.encode(x,out_type=str)
    pred=m.translate_batch([tokens],beam_size=4,max_decoding_length=128)[0].hypotheses[0]
    return ''.join(pred).replace('▁',' ').strip(),len(tokens),len(pred)
log=open('requests.csv','w',newline='')
w=csv.writer(log);w.writerow(['id','input','output','inference_ms','input_tokens','output_tokens'])
class Handler(BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def do_POST(self):
        global num
        q=json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        t=q['messages'][-1]['content']
        if isinstance(t,list):t=t[0]['text']
        match=re.fullmatch(r'Translate into (?:Chinese|中文)\n"""(.*)"""',t,re.S|re.I)
        if not match:
            print(repr(t),flush=True);self.send_error(400);return
        x=match[1]
        start=time.perf_counter()
        y,a,b=translate(x)
        num+=1
        w.writerow([num,x,y,(time.perf_counter()-start)*1000,a,b]);log.flush()
        body=json.dumps(dict(id='local-'+str(num),object='chat.completion',created=int(time.time()),model='opus-mt-en-zh',choices=[dict(index=0,message=dict(role='assistant',content=y),finish_reason='stop')],usage=dict(prompt_tokens=a,completion_tokens=b,total_tokens=a+b))).encode()
        self.send_response(200);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body)
num=0
translate('Warm up')
HTTPServer(('127.0.0.1',18753),Handler).serve_forever()
