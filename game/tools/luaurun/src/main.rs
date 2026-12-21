// Runner Luau kecil untuk unit test modul murni (tanpa API Roblox).
// Pemakaian: luaurun <test.luau> [root_dir]
// Global `load_module(path)` memuat file .luau relatif terhadap root_dir dan mengembalikan nilainya.
use mlua::{Lua, Result, Value};
use std::{env, fs};

fn main() -> Result<()> {
    let args: Vec<String> = env::args().collect();
    let test_path = args.get(1).expect("butuh path test");
    let root = args.get(2).cloned().unwrap_or_else(|| ".".into());
    let lua = Lua::new();
    let root_c = root.clone();
    let loader = lua.create_function(move |lua, path: String| {
        let full = format!("{}/{}", root_c, path);
        let src = fs::read_to_string(&full).map_err(mlua::Error::external)?;
        lua.load(&src).set_name(&full).eval::<Value>()
    })?;
    lua.globals().set("load_module", loader)?;
    let src = fs::read_to_string(test_path).map_err(mlua::Error::external)?;
    match lua.load(&src).set_name(test_path).exec() {
        Ok(()) => Ok(()),
        Err(e) => {
            eprintln!("{}", e);
            std::process::exit(1)
        }
    }
}
