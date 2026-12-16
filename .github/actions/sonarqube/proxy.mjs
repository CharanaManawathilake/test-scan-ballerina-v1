// https on port 9443 for SonarQube on port 9000, and for the files in <lab>/files under /files/.
// Logs "<host> <method> <path> token=<hash>" for each request to <lab>/requests.log.
import crypto from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import https from 'node:https';
import path from 'node:path';

const lab = process.argv[2];
const read = (name) => fs.readFileSync(path.join(lab, name));

function tokenOf(header = '') {
  const [scheme, value = ''] = header.split(' ');
  return scheme === 'Basic' ? Buffer.from(value, 'base64').toString().split(':')[0] : value;
}

https.createServer({ key: read('key.pem'), cert: read('cert.pem') }, (req, res) => {
  const token = tokenOf(req.headers.authorization);
  const hash = token ? crypto.createHash('sha256').update(token).digest('hex').slice(0, 12) : 'none';
  fs.appendFileSync(path.join(lab, 'requests.log'), `${req.headers.host} ${req.method} ${req.url.split('?')[0]} token=${hash}\n`);
  if (req.url.startsWith('/files/')) {
    const file = path.join(lab, 'files', path.basename(req.url));
    if (!fs.existsSync(file)) return res.writeHead(404).end();
    return fs.createReadStream(file).pipe(res.writeHead(200));
  }
  const upstream = http.request({
    host: '127.0.0.1', port: 9000, method: req.method, path: req.url, headers: { ...req.headers, 'x-forwarded-proto': 'https' },
  }, (answer) => answer.pipe(res.writeHead(answer.statusCode, answer.headers)));
  upstream.on('error', () => res.writeHead(502).end());
  return req.pipe(upstream);
}).listen(9443, '127.0.0.1');
