# load_staging.py - raw files -> staging schema (no cleaning, everything stays text)
import duckdb
import config


def find_files(kind):
    """Find e.g. DEMO24Q1.txt ... DEMO25Q4.txt anywhere under data/raw (case-insensitive)."""
    wanted = {f"{kind}{str(y)[2:]}q{q}.txt" for y in config.YEARS for q in config.QUARTERS}
    found = [p for p in config.RAW_DIR.rglob("*.txt") if p.name.lower() in wanted]
    return sorted(found)


def main():
    con = duckdb.connect(str(config.DB_PATH))
    con.execute("create schema if not exists staging")

    for kind in ["demo", "drug", "reac", "outc"]:
        files = find_files(kind)
        if not files:
            raise SystemExit(f"No {kind.upper()} files found in {config.RAW_DIR}")
        file_list = [p.as_posix() for p in files]
        # FAERS files use '$' as the separator; quote='' because text can contain quote marks
        con.execute(f"""
            create or replace table staging.{kind} as
            select * from read_csv({file_list}, delim='$', header=true, quote='', escape='',
                                   all_varchar=true, filename=true, union_by_name=true,
                                   ignore_errors=true, normalize_names=true)""")
        n = con.execute(f"select count(*) from staging.{kind}").fetchone()[0]
        print(f"staging.{kind}: {len(files)} files, {n:,} rows")

    # Drugs@FDA: Products.txt is tab-separated
    products = next(config.RAW_DIR.rglob("Products.txt"), None)
    if products is None:
        raise SystemExit("Products.txt (Drugs@FDA) not found")
    con.execute(f"""
        create or replace table staging.fda_product as
        select * from read_csv('{products.as_posix()}', delim='\t', header=true, quote='', escape='',
                               all_varchar=true, normalize_names=true, ignore_errors=true)""")
    n = con.execute("select count(*) from staging.fda_product").fetchone()[0]
    print(f"staging.fda_product: {n:,} rows")
    con.close()


if __name__ == "__main__":
    main()
