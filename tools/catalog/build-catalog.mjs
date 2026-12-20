// Rebuild bundled catalog assets from the downloaded DummyJSON fixture.
import { readFile, writeFile, mkdir } from 'node:fs/promises';
import { createHash } from 'node:crypto';

const source = JSON.parse(await readFile(new URL('./source-products.json', import.meta.url), 'utf8'));
const definitions = [
  [83, 'Sơ mi caro xanh đen', 'Sơ mi', 329000, 'Xanh đen', '#24374B'],
  [84, 'Áo thun nam họa tiết Aorus', 'Áo thun', 249000, 'Đen', '#242424'],
  [85, 'Sơ mi nam kẻ ô cổ điển', 'Sơ mi', 349000, 'Đỏ caro', '#8E4343'],
  [86, 'Sơ mi nam tay ngắn', 'Sơ mi', 299000, 'Xanh nhạt', '#9AB8CF'],
  [87, 'Sơ mi nam caro thường ngày', 'Sơ mi', 319000, 'Caro', '#655B55'],
  [88, 'Giày Nike Air Jordan 1 đỏ đen', 'Giày', 1890000, 'Đỏ đen', '#AD2525'],
  [89, 'Giày Nike Baseball Cleats', 'Giày', 1590000, 'Đen', '#242424'],
  [90, 'Giày Puma Future Rider', 'Giày', 1390000, 'Phối màu', '#B7B1A3'],
  [91, 'Giày thể thao trắng đỏ', 'Giày', 790000, 'Trắng đỏ', '#F0EAE2'],
  [185, 'Dép nữ phối đen nâu', 'Giày', 449000, 'Đen nâu', '#664B36'],
  [162, 'Đầm xanh dáng xòe', 'Đầm', 459000, 'Xanh', '#386AA6'],
  [163, 'Đầm nữ mùa hè', 'Đầm', 399000, 'Họa tiết', '#E9D5C4'],
  [164, 'Đầm xám thanh lịch', 'Đầm', 429000, 'Xám', '#8B8C8D'],
  [165, 'Đầm ngắn dạo phố', 'Đầm', 379000, 'Họa tiết', '#C5ADAA'],
  [166, 'Đầm kẻ tartan', 'Đầm', 489000, 'Caro', '#9B5555'],
  [172, 'Túi xách nữ xanh', 'Túi', 559000, 'Xanh', '#315C91'],
  [173, 'Túi da nữ Heshe', 'Túi', 899000, 'Nâu', '#81583B'],
  [174, 'Túi xách Prada', 'Túi', 2190000, 'Trung tính', '#A89C90'],
  [175, 'Balo nữ da tổng hợp trắng', 'Túi', 599000, 'Trắng', '#EFEAE4'],
  [176, 'Túi xách nữ đen', 'Túi', 649000, 'Đen', '#252525'],
  [177, 'Đầm dạ hội đen', 'Đầm', 899000, 'Đen', '#202020'],
  [178, 'Set corset da phối chân váy', 'Đầm', 759000, 'Đen', '#292929'],
  [179, 'Set corset và chân váy đen', 'Đầm', 699000, 'Đen', '#242424'],
  [180, 'Đầm Pea nữ tính', 'Đầm', 549000, 'Họa tiết', '#C7BBA5'],
  [181, 'Set Marni đỏ đen', 'Đầm', 1290000, 'Đỏ đen', '#9D3131'],
];
const quote = (value) => JSON.stringify(value).replaceAll('$', '\\$');
const products = [];
const hashes = new Set();
await mkdir('assets/images/catalog', { recursive: true });
for (const [index, [id, title, category, price, colorName, code]] of definitions.entries()) {
  const raw = source.find((p) => p.id === id);
  const images = [];
  for (const [offset, url] of [...new Set(raw.images)].entries()) {
    const imageUrl = new URL(url);
    if (imageUrl.protocol !== 'https:' || imageUrl.hostname !== 'cdn.dummyjson.com') throw Error('Unexpected asset host');
    const path = `assets/images/catalog/${id}-${offset + 1}.webp`;
    let bytes;
    try { bytes = await readFile(path); } catch {
      const response = await fetch(imageUrl);
      if (!response.ok || !response.headers.get('content-type')?.startsWith('image/')) throw Error(`Invalid image ${url}`);
      bytes = Buffer.from(await response.arrayBuffer());
      await writeFile(path, bytes);
    }
    const hash = createHash('sha256').update(bytes).digest('hex');
    if (hashes.has(hash)) {
      console.log(`Skipped duplicate photograph ${path}`);
      continue;
    }
    hashes.add(hash);
    images.push(path);
  }
  if (images.length < 2) throw Error(`Missing alternate views for ${id}`);
  products.push({
    id: `prod_catalog_${id}`, pieceNumber: String(index + 9).padStart(2, '0'),
    title, brand: raw.brand || 'NÉORA Selection',
    subCategory: `${raw.category.startsWith('mens') ? 'NAM' : 'NỮ'} • ${category.toUpperCase()}`,
    category, price, composition: 'Xem bề mặt, phom dáng và các chi tiết trong bộ ảnh sản phẩm.',
    description: `${title}. Bộ ảnh gồm ${images.length} góc chụp của cùng một mẫu. Sản phẩm mẫu phục vụ trải nghiệm danh mục NÉORA.`,
    sizes: category === 'Túi' ? ['Một cỡ'] : category === 'Giày' ? ['39', '40', '41', '42', '43'] : ['S', 'M', 'L', 'XL'],
    colors: [{ name: colorName, code }], imageType: 'asset', imagePath: images[0], imagePaths: images,
    tag: 'MỚI', heroPiece: false, active: true, stockPerVariant: 20,
    source: { provider: 'DummyJSON', id, url: `https://dummyjson.com/products/${id}`, images: raw.images },
  });
}
await writeFile('tools/catalog/products.json', JSON.stringify(products, null, 2) + '\n');
// Add only brand-new identifiers. Re-running never resets price, stock or
// availability of an existing product, nor alters orders/reservations.
await writeFile('tools/catalog/import-products.sql', `\\set ON_ERROR_STOP on
BEGIN;
CREATE TEMP TABLE catalog_import ON COMMIT DROP AS
SELECT value AS data FROM jsonb_array_elements($catalog$${JSON.stringify(products)}$catalog$::jsonb);
CREATE TEMP TABLE catalog_inserted(id text PRIMARY KEY) ON COMMIT DROP;
WITH inserted AS (
  INSERT INTO product.products(id,piece_number,title,brand,sub_category,category,price,
    composition,description,image_type,image_path,tag,hero_piece,rating,review_count,
    sold_count,active,created_at,updated_at)
  SELECT data->>'id',data->>'pieceNumber',data->>'title',data->>'brand',data->>'subCategory',
    data->>'category',(data->>'price')::numeric,data->>'composition',data->>'description',
    data->>'imageType',data->>'imagePath',data->>'tag',false,0,0,0,true,CURRENT_TIMESTAMP,CURRENT_TIMESTAMP
  FROM catalog_import ON CONFLICT(id) DO NOTHING RETURNING id
) INSERT INTO catalog_inserted SELECT id FROM inserted;
INSERT INTO product.product_sizes(product_id,position,size)
SELECT data->>'id',(s.ordinality-1)::int,s.value
FROM catalog_import JOIN catalog_inserted i ON i.id=data->>'id',
  LATERAL jsonb_array_elements_text(data->'sizes') WITH ORDINALITY s(value,ordinality);
INSERT INTO product.product_colors(product_id,position,color_code,color_name)
SELECT data->>'id',(c.ordinality-1)::int,c.value->>'code',c.value->>'name'
FROM catalog_import JOIN catalog_inserted i ON i.id=data->>'id',
  LATERAL jsonb_array_elements(data->'colors') WITH ORDINALITY c(value,ordinality);
SELECT set_config('app.stock_actor_type','CATALOG_IMPORT',true),
  set_config('app.stock_actor','neora-catalog-25',true),
  set_config('app.stock_reason','Initial stock for 25 additional demo products',true);
INSERT INTO inventory.inventory_variants(id,product_id,size,color,available,active)
SELECT encode(sha256(convert_to(i.id,'UTF8') || decode('00','hex') || convert_to(s.size,'UTF8') || decode('00','hex') || convert_to(c.color_name,'UTF8')),'hex'),i.id,s.size,c.color_name,20,true
FROM catalog_inserted i JOIN product.product_sizes s ON s.product_id=i.id
JOIN product.product_colors c ON c.product_id=i.id;
SELECT count(*) AS new_products FROM catalog_inserted;
COMMIT;
`);
const dart = products.map((p) => `  ProductEntity(
    id: ${quote(p.id)}, pieceNumber: ${quote(p.pieceNumber)}, title: ${quote(p.title)},
    brand: ${quote(p.brand)}, subCategory: ${quote(p.subCategory)}, category: ${quote(p.category)},
    price: ${p.price}, composition: ${quote(p.composition)}, description: ${quote(p.description)},
    availableSizes: ${JSON.stringify(p.sizes)},
    availableColors: [Color(0xFF${p.colors[0].code.slice(1)})], colorNames: [${quote(p.colors[0].name)}],
    imageType: 'asset', imagePath: ${quote(p.imagePath)}, imagePaths: ${JSON.stringify(p.imagePaths)},
    tag: 'MỚI', rating: 0, reviewCount: 0, soldCount: 0,
  ),`).join('\n');
await writeFile('lib/features/home/data/repositories/expanded_product_catalog.dart', `// Generated by tools/catalog/build-catalog.mjs.\nimport 'package:flutter/material.dart';\nimport '../../domain/entities/product_entity.dart';\n\nconst expandedProductCatalog = [\n${dart}\n];\n`);
await writeFile('lib/core/media/data/bundled_product_images.dart', `// Gallery assets bundled with the app, keyed by the API cover path.\n// Generated by tools/catalog/build-catalog.mjs.\nimport 'legacy_product_images.dart';\n\nconst bundledProductImages = <String, List<String>>{\n  ...legacyProductImages,\n${products.map((p) => `  ${quote(p.imagePath)}: ${JSON.stringify(p.imagePaths)},`).join('\n')}\n};\n`);
console.log(`Prepared ${products.length} products and ${hashes.size} distinct photographs.`);
