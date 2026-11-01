// Valida os exemplos de contracts/examples contra os schemas de contracts/schemas.
// examples/validos/*.json precisam passar; examples/invalidos/*.json precisam falhar.
// Uso: npm run validar (dentro de contracts/)
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join, relative } from "node:path";
import { fileURLToPath } from "node:url";
import Ajv2020 from "ajv/dist/2020.js";
import addFormats from "ajv-formats";

const raiz = fileURLToPath(new URL("..", import.meta.url));
const ENVELOPE_ID = "https://contracts.acsdiag.local/schemas/resultado.v1.schema.json";

function arquivosJson(pasta) {
  return readdirSync(pasta).flatMap((nome) => {
    const caminho = join(pasta, nome);
    if (statSync(caminho).isDirectory()) return arquivosJson(caminho);
    return nome.endsWith(".json") ? [caminho] : [];
  });
}

const lerJson = (caminho) => JSON.parse(readFileSync(caminho, "utf8"));

// strictRequired desligado: os "required" dentro de if/then citam campos definidos na raiz do envelope.
const ajv = new Ajv2020({ allErrors: true, strict: true, strictTypes: false, strictRequired: false });
addFormats(ajv);
for (const arquivo of arquivosJson(join(raiz, "schemas"))) ajv.addSchema(lerJson(arquivo));
const validar = ajv.getSchema(ENVELOPE_ID);
if (!validar) throw new Error(`Schema ${ENVELOPE_ID} não encontrado`);

let falhas = 0;
for (const [pasta, deveSerValido] of [["validos", true], ["invalidos", false]]) {
  for (const arquivo of arquivosJson(join(raiz, "examples", pasta))) {
    const valido = validar(lerJson(arquivo));
    const nome = relative(raiz, arquivo).replaceAll("\\", "/");
    if (valido === deveSerValido) {
      console.log(`ok    ${nome}`);
    } else {
      falhas++;
      console.log(`FALHA ${nome}: esperado ${deveSerValido ? "válido" : "inválido"}`);
      if (validar.errors) console.log(ajv.errorsText(validar.errors, { separator: "\n      " }).replace(/^/, "      "));
    }
  }
}

console.log(falhas ? `\n${falhas} exemplo(s) com resultado inesperado.` : "\nTodos os exemplos conferem com o contrato.");
process.exit(falhas ? 1 : 0);
