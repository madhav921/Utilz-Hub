"""Generates lib/core/data/*.dart from mendeleev (periodic table) and scipy (CODATA constants)."""
import math, re
from mendeleev.fetch import fetch_table
import scipy.constants as sc

SUP = str.maketrans('0123456789', '⁰¹²³⁴⁵⁶⁷⁸⁹')
def cfg(s):
    return re.sub(r'([spdf])(\d+)', lambda m: m.group(1) + m.group(2).translate(SUP), s or '')

cat_names = {1:'Nonmetal',2:'Noble gas',3:'Alkali metal',4:'Alkaline earth metal',5:'Metalloid',
             6:'Halogen',7:'Post-transition metal',8:'Transition metal',9:'Lanthanide',10:'Actinide'}
t = fetch_table('elements').sort_values('atomic_number')
synthetic = {43, 61} | set(range(84, 90)) | set(range(93, 119))
lines = []
for _, r in t.iterrows():
    z = int(r.atomic_number)
    w = float(r.atomic_weight)
    if z in synthetic:
        mass = f'[{round(w)}]'
    else:
        mass = f'{w:.3f}'.rstrip('0').rstrip('.')
    g = 'null' if (r.group_id != r.group_id or r.group_id is None) else int(r.group_id)
    en = r.en_pauling
    en = 'null' if en != en or en is None else f'{float(en):.2f}'
    sid = int(r.series_id) if r.series_id == r.series_id else 0
    lines.append(f"  ChemElement({z}, '{r.symbol}', '{r['name']}', '{mass}', {g}, {int(r.period)}, '{r.block}', '{cat_names.get(sid,'Unknown')}', '{cfg(r.electronic_configuration)}', {en}),")

with open('/home/claude/utilz-hub/lib/core/data/periodic_table.dart', 'w') as f:
    f.write("""// GENERATED from the `mendeleev` Python package — do not edit by hand.
// Masses: standard atomic weights; [n] = mass number of the most stable isotope.

class ChemElement {
  final int number;
  final String symbol;
  final String name;
  final String mass;
  final int? group;
  final int period;
  final String block;
  final String category;
  final String configuration;
  final double? electronegativity;

  const ChemElement(this.number, this.symbol, this.name, this.mass, this.group,
      this.period, this.block, this.category, this.configuration,
      this.electronegativity);
}

const List<ChemElement> elements = [
""" + '\n'.join(lines) + "\n];\n")

# ── Constants ─────────────────────────────────────────────
pc = sc.physical_constants
def c(key):
    v, unit, unc = pc[key]; return v, unit
rows = [
 ('Speed of light in vacuum', 'c', *c('speed of light in vacuum')),
 ('Planck constant', 'h', pc['Planck constant'][0], 'J s'),
 ('Reduced Planck constant', 'ħ', *c('reduced Planck constant')),
 ('Elementary charge', 'e', *c('elementary charge')),
 ('Gravitational constant', 'G', *c('Newtonian constant of gravitation')),
 ('Standard gravity', 'g', sc.g, 'm s^-2'),
 ('Avogadro constant', 'Nₐ', *c('Avogadro constant')),
 ('Boltzmann constant', 'k', *c('Boltzmann constant')),
 ('Molar gas constant', 'R', *c('molar gas constant')),
 ('Faraday constant', 'F', *c('Faraday constant')),
 ('Electron mass', 'mₑ', *c('electron mass')),
 ('Proton mass', 'mₚ', *c('proton mass')),
 ('Neutron mass', 'mₙ', *c('neutron mass')),
 ('Atomic mass unit', 'u', *c('atomic mass constant')),
 ('Vacuum permittivity', 'ε₀', *c('vacuum electric permittivity')),
 ('Vacuum permeability', 'μ₀', *c('vacuum mag. permeability')),
 ('Coulomb constant', 'k', 1/(4*math.pi*pc['vacuum electric permittivity'][0]), 'N m^2 C^-2'),
 ('Stefan–Boltzmann constant', 'σ', *c('Stefan-Boltzmann constant')),
 ('Wien displacement constant', 'b', *c('Wien wavelength displacement law constant')),
 ('Rydberg constant', 'R∞', *c('Rydberg constant')),
 ('Bohr radius', 'a₀', *c('Bohr radius')),
 ('Fine-structure constant', 'α', *c('fine-structure constant')),
 ('Electron volt', 'eV', *c('electron volt')),
 ('Standard atmosphere', 'atm', sc.atm, 'Pa'),
 ('Molar volume of ideal gas (273.15 K, 101.325 kPa)', 'Vₘ', *c('molar volume of ideal gas (273.15 K, 101.325 kPa)')),
 ('Speed of sound in air (20 °C, approx.)', 'v', 343.0, 'm s^-1'),
]
def unit(u):
    u = u.strip()
    u = re.sub(r'\^(-?\d+)', lambda m: m.group(1).translate(str.maketrans('-0123456789','⁻⁰¹²³⁴⁵⁶⁷⁸⁹')), u)
    return u.replace(' ', '·') if u else '—'
def fmt(v):
    s = repr(float(v))
    return s
out = []
for name, sym, val, u in rows:
    out.append(f"  PhysicalConstant('{name}', '{sym}', {fmt(val)}, '{unit(u)}'),")
with open('/home/claude/utilz-hub/lib/core/data/constants.dart', 'w') as f:
    f.write(f"""// GENERATED from scipy.constants (CODATA 2022) — do not edit by hand.

class PhysicalConstant {{
  final String name;
  final String symbol;
  final double value;
  final String unit;
  const PhysicalConstant(this.name, this.symbol, this.value, this.unit);
}}

const List<PhysicalConstant> physicalConstants = [
""" + '\n'.join(out) + """
];

const List<PhysicalConstant> mathConstants = [
  PhysicalConstant('Pi', 'π', 3.141592653589793, '—'),
  PhysicalConstant("Euler's number", 'e', 2.718281828459045, '—'),
  PhysicalConstant('Golden ratio', 'φ', 1.618033988749895, '—'),
  PhysicalConstant('Square root of 2', '√2', 1.4142135623730951, '—'),
  PhysicalConstant('Natural log of 2', 'ln 2', 0.6931471805599453, '—'),
  PhysicalConstant('Natural log of 10', 'ln 10', 2.302585092994046, '—'),
];
""")
print('ok', len(lines), len(rows))
