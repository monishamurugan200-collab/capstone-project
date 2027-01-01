class DataLoader():
    def __init__(self):
        self.catalog = "dev"
        self.db = "faultlog_p_db"
        self.volume_name = "datasets"
        self.owner = "monishamurugan200-collab"
        self.repo = "capstone-project"

    def cleanup_dir(self, dest_path):
        print(f"Cleaning {dest_path}...", end='')
        dbutils.fs.rm(dest_path, recurse=True)
        dbutils.fs.mkdirs(dest_path)
        print("Done")

    def clean_ingest_data(self, source, dest):
        import requests

        dest_path = f"/Volumes/{self.catalog}/{self.db}/{self.volume_name}/{dest}"
        api_url = f"https://api.github.com/repos/{self.owner}/{self.repo}/contents/{source}"

        response = requests.get(api_url)
        response.raise_for_status()
        self.cleanup_dir(dest_path)

        print("Downloading files...", end='')
        for file in response.json():
            if file["name"] == "industrial_maintenance_copilot_seed.sql":
                with open(f"{dest_path}/{file['name']}", "wb") as f:
                    f.write(requests.get(file["download_url"]).content)
        print("Done")

loader = DataLoader()
loader.clean_ingest_data("", "log_p")