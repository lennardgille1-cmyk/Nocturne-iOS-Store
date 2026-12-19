export const defaults={credits:1000,scope:0,upgrades:[],discoveries:[],gallery:[],research:[],stats:{observations:0,creditsEarned:0}};
export function load(){try{return {...defaults,...JSON.parse(localStorage.getItem('astroscape-save')||'{}')}}catch{return structuredClone(defaults)}}
export function save(state){localStorage.setItem('astroscape-save',JSON.stringify(state));}