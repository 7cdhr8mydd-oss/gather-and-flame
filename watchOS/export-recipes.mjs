import { readFileSync, writeFileSync } from 'node:fs';
import { Script } from 'node:vm';

const page = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const declarations = [
  'const recipes=[',
  'const signatureSource=',
  'const parseSignature=',
  'const signature=',
  'const twistIngredients=',
  'const twistMethod=',
  'recipes.push(["The Smoky Salmon Fire Twists"',
].map(prefix => {
  const start = page.indexOf(prefix);
  if (start < 0) throw new Error('Recipe source missing: ' + prefix);
  const end = prefix === 'const recipes=[' ? page.indexOf('\n];', start) + 3 : page.indexOf('\n', start);
  return page.slice(start, end);
});
const source = new Script(declarations.join('\n') + '\n;({recipes, signature, twistMethod, twistIngredients, twistDip})');
const { recipes, signature, twistMethod, twistIngredients, twistDip } = source.runInNewContext({}, { timeout: 1000 });

const ingredient = ([name, amount, unit]) => amount + ' ' + unit + ' ' + name;
const sentences = method => method.split(/(?<=[.!?])\s+(?=[A-Z])/);
const burgers = signature.map((burger, index) => ({
  title: burger.name,
  category: 'Burgers',
  summary: burger.subtitle + ' · Makes 1 burger',
  ingredients: [...burger.mix, ...burger.season, ...burger.other, ...burger.sauce].map(ingredient),
  steps: [
    ...sentences(burger.method),
    'Keep mince cold, mix in seasoning gently, ' +
      (index < 8 ? 'form two 80g meat portions and smash on a hot griddle' : 'form one 150g meat portion and cook thoroughly') +
      '. Cook to 75°C core, toast bun.',
    ...sentences(burger.build),
  ],
}));
const catalogue = recipes.map(([title, category, summary, detail]) => {
  if (title === 'The Smoky Salmon Fire Twists') {
    return {
      title, category, summary: 'Makes about 20. ' + summary,
      ingredients: [...twistIngredients.map(ingredient), ...twistDip.map(row => 'Dip · ' + ingredient(row))],
      steps: [...sentences(twistMethod), 'Mix the dip ingredients and chill 20 minutes.'],
    };
  }
  const burger = burgers.find(entry => entry.title === title);
  if (burger) return burger;
  const [ingredients, method] = detail.replace(/^Ingredients: /, '').split(' Method: ');
  return {
    title, category, summary,
    ingredients: ingredients.split('; ').map(item => item.trim()),
    steps: method ? method.split(/(?:^|\s)\d+\.\s/).filter(Boolean) : [],
  };
});
catalogue.push(...burgers.filter(burger => !catalogue.some(recipe => recipe.title === burger.title)));
writeFileSync(new URL('./Recipes.json', import.meta.url), JSON.stringify(catalogue, null, 2) + '\n');
