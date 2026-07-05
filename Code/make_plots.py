import sqlite3, pandas as pd
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DB, OUT = ROOT / "Database"/ "gbtp.db", ROOT / "Output"
OUT.mkdir(exist_ok=True)
C, C2 = "#2C6E7F", "#9DB4BF"
plt.rcParams.update({"figure.dpi":130,"font.size":10,"axes.spines.top":False,
                     "axes.spines.right":False,"axes.titlesize":12,"axes.titleweight":"bold"})

def q(con,s): return pd.read_sql_query(s,con)

def main():
    con = sqlite3.connect(DB)

    d = q(con,"SELECT * FROM v_issuer_type").sort_values("volume_usd_bn")
    fig,ax=plt.subplots(figsize=(7.5,4)); ax.barh(d.issuer_type,d.volume_usd_bn,color=C)
    ax.set_xlabel("Volume issued (USD bn)"); fig.suptitle("Green bonds issuance by issuer type", fontweight="bold", fontsize=12)
    fig.tight_layout(); fig.savefig(OUT/"01_issuer_type.png",bbox_inches="tight"); plt.close()

    d = q(con,"SELECT * FROM v_category_asis").sort_values("disbursed_usd_bn").tail(12)
    fig,ax=plt.subplots(figsize=(7.5,5)); ax.barh(d.category,d.disbursed_usd_bn,color=C)
    ax.set_xlabel("Disbursed (USD bn)"); fig.suptitle("Disbursement by use of proceeds category", fontweight="bold", fontsize=12)
    fig.tight_layout(); fig.savefig(OUT/"02_category_asis.png",bbox_inches="tight"); plt.close()

    d = q(con,"SELECT * FROM v_taxonomy_objective").sort_values("disbursed_usd_bn")
    fig,ax=plt.subplots(figsize=(7.5,4.2)); ax.barh(d.taxonomy_objective,d.disbursed_usd_bn,color=C)
    ax.set_xlabel("Disbursed (USD bn)"); fig.suptitle("Disbursement mapped to EU Taxonomy objectives", fontweight="bold", fontsize=12)
    fig.tight_layout(); fig.savefig(OUT/"03_taxonomy.png",bbox_inches="tight"); plt.close()

    d = q(con,"SELECT * FROM v_impact_inventory").head(12).sort_values("n_bonds_reporting")
    fig,ax=plt.subplots(figsize=(7.5,5)); ax.barh(d.indicator+"  ("+d.unit+")",d.n_bonds_reporting,color=C2)
    ax.set_xlabel("Number of bonds reporting this indicator")
    fig.suptitle("Impact indicators inventory", fontweight="bold", fontsize=12)
    fig.tight_layout(); fig.savefig(OUT/"04_impact_inventory.png",bbox_inches="tight"); plt.close()

    d = q(con,"SELECT * FROM v_transparency").sort_values("pct_reporting_impact")
    import numpy as np
    y=np.arange(len(d)); h=0.38
    fig,ax=plt.subplots(figsize=(7.5,4.2))
    ax.barh(y+h/2,d.pct_reporting_impact,h,color=C,label="Reports impact KPI")
    ax.barh(y-h/2,d.pct_reporting_allocation,h,color=C2,label="Reports allocation")
    ax.set_yticks(y); ax.set_yticklabels(d.issuer_type); ax.set_xlabel("% of bonds")
    fig.suptitle("Reporting transparency by issuer type", fontweight="bold", fontsize=12); ax.legend(frameon=False)
    fig.tight_layout(); fig.savefig(OUT/"05_transparency.png",bbox_inches="tight"); plt.close()

    con.close(); print("charts written to",OUT)

if __name__=="__main__": main()
